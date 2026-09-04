import assert from "node:assert/strict";
import test from "node:test";
import * as admin from "firebase-admin";
import {cleanupKycUpload, KYC_LEASE_MS, validKycLease} from "../designer_kyc_upload_cleanup";

const id = "abcdefghijklmnopqrst";
const now = 2 * KYC_LEASE_MS;
function harness(overrides: Record<string, unknown> = {}, code?: number) {
  let lease: any = {schemaVersion: 1, ownerUid: "owner", state: "pending",
    storagePath: `architects/credentials_leased/owner/${id}/document`,
    createdAt: admin.firestore.Timestamp.fromMillis(0), ...overrides};
  let deletes = 0;
  let failure = code;
  let verification: any = {};
  const db: any = {
    collection: (name: string) => ({doc: () => ({name})}),
    runTransaction: async (fn: any) => fn({
      get: async (ref: any) => ({data: () => ref.name === "architect_verification" ? verification : lease}),
      update: (_: any, data: any) => {lease = {...lease, ...data};},
    }),
  };
  const bucket: any = {file: (path: string) => {
    assert.equal(path, `architects/credentials_leased/owner/${id}/document`);
    return {
      getMetadata: async () => [{generation: "9007199254740993", metadata: {
        ownerUid: "owner", kycLeaseId: id, kycLeaseVersion: "1",
      }}],
      delete: async (options: any) => {
        assert.equal(lease.state, "deleting");
        assert.deepEqual(options, {ifGenerationMatch: "9007199254740993"});
        deletes++;
        if (failure) throw Object.assign(new Error("storage failure"), {code: failure});
      },
    };
  }};
  return {db, bucket, lease: () => lease, deletes: () => deletes,
    recover: () => {failure = undefined;},
    reference: (reviewed = false) => {verification = {[reviewed ? "reviewedCredentialStoragePath" : "credentialStoragePath"]: lease.storagePath};}};
}

test("only versioned canonical leased paths are eligible, never legacy paths", () => {
  assert.equal(validKycLease(id, harness().lease()), true);
  for (const patch of [{schemaVersion: 0}, {storagePath: "architects/credentials/owner/old.pdf"},
    {ownerUid: "other"}, {createdAt: 0}]) assert.equal(validKycLease(id, harness(patch).lease()), false);
});

test("attached, reviewed, unexpired and claimed evidence is never deleted", async () => {
  for (const patch of [{state: "attached"}, {state: "retained"},
    {attachedAt: admin.firestore.Timestamp.fromMillis(1)}, {submissionRevision: 1},
    {createdAt: admin.firestore.Timestamp.fromMillis(now)},
    {state: "deleting", nextAttemptAt: admin.firestore.Timestamp.fromMillis(now + 1)}]) {
    const h = harness(patch);
    await cleanupKycUpload(h.db, h.bucket, id, now);
    assert.equal(h.deletes(), 0);
  }
});

test("canonical reference conservatively retains even an inconsistent pending lease", async () => {
  for (const reviewed of [true, false]) {
    const h = harness(); h.reference(reviewed);
    await cleanupKycUpload(h.db, h.bucket, id, now);
    assert.equal(h.deletes(), 0); assert.equal(h.lease().state, "retained");
  }
});

test("delete is claimed first, generation-safe and retried after transient/412 failures", async () => {
  for (const code of [403, 412, 503]) {
    const h = harness({}, code);
    await assert.rejects(cleanupKycUpload(h.db, h.bucket, id, now));
    assert.equal(h.lease().state, "deleting");
    assert.equal(await cleanupKycUpload(h.db, h.bucket, id, now), "skipped");
    h.recover();
    assert.equal(await cleanupKycUpload(h.db, h.bucket, id, now + KYC_LEASE_MS), "cleaned");
    assert.equal(h.deletes(), 2);
  }
});

test("404 is successful but tombstone remains to catch late uploads", async () => {
  const h = harness({}, 404);
  assert.equal(await cleanupKycUpload(h.db, h.bucket, id, now), "cleaned");
  assert.equal(h.lease().state, "deleting");
  h.recover();
  assert.equal(await cleanupKycUpload(h.db, h.bucket, id, now + KYC_LEASE_MS), "cleaned");
  assert.equal(h.deletes(), 2);
});
