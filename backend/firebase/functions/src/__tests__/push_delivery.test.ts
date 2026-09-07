import {test} from "node:test";
import assert from "node:assert/strict";
import type {Messaging} from "firebase-admin/messaging";
import {collectPushTokens, sendPushToDevices} from "../push_delivery";

test("legacy device remains eligible with an empty or different token array", () => {
  assert.deepEqual(collectPushTokens({fcmTokens: [], fcmToken: " legacy "}), ["legacy"]);
  assert.deepEqual(collectPushTokens({fcmTokens: ["current", " current ", null], fcmToken: "legacy"}), ["current", "legacy"]);
  assert.deepEqual(collectPushTokens(undefined), []);
});

test("retry only temporary failures; never resend accepted devices or prune credentials/payload errors", async () => {
  const calls: string[][] = [];
  const fake = {sendEachForMulticast: async ({tokens}: {tokens: string[]}) => {
    calls.push(tokens);
    return {responses: tokens.map((token) => token === "good" || (token === "retry" && calls.length > 1) ?
      {success: true} : {success: false, error: {code: {
        retry: "messaging/server-unavailable", expired: "messaging/registration-token-not-registered",
        apple: "messaging/third-party-auth-error", payload: "messaging/invalid-argument",
      }[token]}})};
  }} as unknown as Pick<Messaging, "sendEachForMulticast">;
  const result = await sendPushToDevices(fake, ["good", "retry", "expired", "apple", "payload"], "Title", "Body", {}, async () => {});
  assert.deepEqual(calls, [["good", "retry", "expired", "apple", "payload"], ["retry"]]);
  assert.equal(result.accepted, 2);
  assert.equal(result.failed, 3);
  assert.deepEqual(result.invalidTokens, ["expired"]);
});

test("no devices performs no send; batches stay within FCM limit", async () => {
  const sizes: number[] = [];
  const fake = {sendEachForMulticast: async ({tokens}: {tokens: string[]}) => {
    sizes.push(tokens.length); return {responses: tokens.map(() => ({success: true}))};
  }} as unknown as Pick<Messaging, "sendEachForMulticast">;
  assert.equal((await sendPushToDevices(fake, [], "t", "b", {})).attempted, 0);
  const result = await sendPushToDevices(fake, Array.from({length: 501}, (_, i) => String(i)), "t", "b", {});
  assert.deepEqual(sizes, [500, 1]);
  assert.equal(result.accepted, 501);
});

test("persistent transient failures stop after three attempts", async () => {
  let calls = 0;
  const fake = {sendEachForMulticast: async () => {
    calls++; return {responses: [{success: false, error: {code: "messaging/server-unavailable"}}]};
  }} as unknown as Pick<Messaging, "sendEachForMulticast">;
  const result = await sendPushToDevices(fake, ["t"], "t", "b", {}, async () => {});
  assert.equal(calls, 3); assert.equal(result.failed, 1); assert.equal(result.accepted, 0);
});
