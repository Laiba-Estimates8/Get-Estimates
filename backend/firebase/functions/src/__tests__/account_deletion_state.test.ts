import assert from "node:assert/strict";
import test from "node:test";
import {accountDeletionLoginAction, canClaimAccountDeletion} from "../account_deletion_state";

const timestamp = (millis: number) => ({toMillis: () => millis});
const pending = {accountStatus: "pending_deletion", accountDeletionScheduledFor: timestamp(100)};

test("recovery and purge have exclusive deadline boundaries", () => {
  for (const now of [99, 100, 101]) {
    assert.equal(accountDeletionLoginAction(pending, now), now < 100 ? "cancel" : "blocked");
    assert.equal(canClaimAccountDeletion(pending, now), now >= 100);
  }
});

test("cancelled, missing and rescheduled users cannot be claimed from a stale scan", () => {
  for (const user of [undefined, {}, {...pending, accountStatus: "active"},
    {...pending, accountDeletionScheduledFor: timestamp(200)}]) {
    assert.equal(canClaimAccountDeletion(user, 100), false);
  }
});

test("a claim blocks restoration, but due pending cleanup remains retryable", () => {
  const claimed = {...pending, accountDeletionProcessingAt: timestamp(100),
    accountDeletionLastError: "cleanup_failed"};
  assert.equal(accountDeletionLoginAction(claimed, 99), "blocked");
  assert.equal(accountDeletionLoginAction({...claimed, accountStatus: "active"}, 99), "blocked");
  assert.equal(canClaimAccountDeletion(claimed, 101), true);
});

test("invalid pending deadlines fail closed without changing unrelated users", () => {
  for (const value of [undefined, null, 100, "100", {}, timestamp(NaN), timestamp(Infinity)]) {
    const user = {...pending, accountDeletionScheduledFor: value};
    assert.equal(accountDeletionLoginAction(user, 99), "blocked");
    assert.equal(canClaimAccountDeletion(user, 101), false);
  }
  assert.equal(accountDeletionLoginAction({}, 100), "none");
  assert.equal(accountDeletionLoginAction({accountStatus: "verification_required"}, 100), "none");
});
