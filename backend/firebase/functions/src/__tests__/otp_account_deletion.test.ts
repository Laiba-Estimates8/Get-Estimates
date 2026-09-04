import assert from "node:assert/strict";
import test, {TestContext} from "node:test";
import * as admin from "firebase-admin";
import {resolveOtpAuthResult, resolveVerifiedOtpAuth} from "../otp_auth";
import {canClaimAccountDeletion} from "../account_deletion_state";

const uid = "deletion-race-test";
const phone = "+923001234567";
const timestamp = (n: number) => admin.firestore.Timestamp.fromMillis(n);
const pending = {accountStatus: "pending_deletion", accountDeletionScheduledFor: timestamp(100),
  accountDeletionRequestedAt: timestamp(1), role: "homeOwner", fullName: "Saved name", city: "Saved city"};

// Exercise compiled callable/resolver code with no network, OTP delivery or credentials.
function harness(t: TestContext, initial: Record<string, unknown>, retry?: () => Record<string, unknown>) {
  let user = {...initial};
  let writes = 0;
  let attempts = 0;
  let now = 99;
  const db = admin.firestore();
  const auth = admin.auth();
  const snapshot = () => ({exists: true, data: () => ({...user})});
  t.mock.method(Date, "now", () => now);
  t.mock.method(auth, "getUser", async () => ({uid, phoneNumber: phone, providerData: []}));
  t.mock.method(auth, "getUserByPhoneNumber", async () => ({uid, phoneNumber: phone, providerData: []}));
  t.mock.method(auth, "updateUser", async () => {throw new Error("Unexpected Auth mutation");});
  t.mock.method(auth, "createCustomToken", async () => {throw new Error("Unexpected token mint");});
  t.mock.method(auth, "deleteUser", async () => {throw new Error("Unexpected Auth deletion");});
  t.mock.method(db, "collection", (name: string) => ({doc: () => ({
    name,
    get: async () => name === "phone_account_index"
      ? {exists: true, data: () => ({uid, status: "active"})} : snapshot(),
    set: async () => {assert.notEqual(name, "users", "user writes must be transactional");},
  })}));
  t.mock.method(db, "runTransaction", async (callback: any) => {
    for (;;) {
      attempts++;
      let payload: Record<string, unknown> | undefined;
      const result = await callback({
        get: async (ref: any) => {assert.equal(ref.name, "users"); return snapshot();},
        set: (ref: any, data: Record<string, unknown>, options: unknown) => {
          assert.equal(ref.name, "users"); assert.deepEqual(options, {merge: true}); payload = data;
        },
      });
      // Simulate Firestore discarding a conflicted write and rerunning the callback.
      if (attempts === 1 && retry) {user = retry(); now = 101; continue;}
      if (payload) {
        writes++;
        for (const [key, value] of Object.entries(payload)) {
          if (value instanceof admin.firestore.FieldValue &&
              value.isEqual(admin.firestore.FieldValue.delete())) delete user[key];
          else user[key] = value;
        }
      }
      return result;
    }
  });
  return {user: () => user, writes: () => writes, attempts: () => attempts};
}

function callable() {
  return resolveOtpAuthResult.run({requestedRole: "homeOwner", flow: "signin", phoneE164: phone}, {
    auth: {uid, token: {phone_number: phone, firebase: {sign_in_provider: "phone"}}},
  } as any);
}

test("callable cancels within the window; a stale purge scan must skip the restored user", async (t) => {
  const h = harness(t, pending);
  const result = await callable();
  assert.equal(result.status, "signin_success");
  assert.equal(h.user().accountStatus, "active");
  assert.equal(h.user().accountDeletionScheduledFor, undefined);
  assert.equal(h.user().accountDeletionRequestedAt, undefined);
  assert.equal(h.user().fullName, "Saved name");
  assert.equal(h.user().city, "Saved city");
  assert.equal(h.writes(), 1);
  assert.equal(canClaimAccountDeletion(h.user(), 101), false);
});

test("callable retries a conflicting claim and refuses restoration without committing a write", async (t) => {
  const claimed = {...pending, accountDeletionProcessingAt: timestamp(100)};
  const h = harness(t, pending, () => claimed);
  await assert.rejects(callable(), {code: "failed-precondition"});
  assert.equal(h.attempts(), 2);
  assert.equal(h.writes(), 0);
  assert.deepEqual(h.user(), claimed);
  assert.equal(canClaimAccountDeletion(h.user(), 101), true);
});

test("transaction retry rechecks the clock when the recovery window expires", async (t) => {
  const h = harness(t, pending, () => ({...pending}));
  await assert.rejects(callable(), {code: "failed-precondition"});
  assert.equal(h.attempts(), 2);
  assert.equal(h.writes(), 0);
});

test("shared hybrid OTP resolver refuses claimed restoration for every public role", async (t) => {
  for (const requestedRole of ["homeOwner", "fabricator", "architect"] as const) {
    await t.test(requestedRole, async (st) => {
      const h = harness(st, {...pending, accountDeletionProcessingAt: timestamp(98)});
      await assert.rejects(resolveVerifiedOtpAuth({callerUid: uid, phoneE164: phone,
        requestedRole, flow: "signin"}), {code: "failed-precondition"});
      assert.equal(h.writes(), 0);
    });
  }
});

test("ordinary sign-in still preserves the existing profile", async (t) => {
  const h = harness(t, {role: "homeOwner", fullName: "Saved name", city: "Saved city"});
  assert.equal((await callable()).status, "signin_success");
  assert.equal(h.user().fullName, "Saved name");
  assert.equal(h.user().accountDeletionCancelledAt, undefined);
});
