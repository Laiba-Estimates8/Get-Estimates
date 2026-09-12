import test from "node:test";
import assert from "node:assert/strict";
import {buildDataPayload} from "../notification_push";

test("push preserves supported story, conversation and route identifiers as strings", () => {
  const payload = buildDataPayload({notificationId: "n1", storyId: "s1", ownerId: "u1", inquiryId: "i1",
    bidProjectId: "b1", vendorId: "v1", route: "/role/fabricator/messages", action: "story_reply", unsupported: {value: 1}});
  for (const [key, value] of Object.entries({notificationId: "n1", storyId: "s1", ownerId: "u1", inquiryId: "i1", bidProjectId: "b1", vendorId: "v1"})) {
    assert.equal(payload[key], value);
  }
  assert.equal(payload.unsupported, undefined);
  assert.ok(Object.values(payload).every(value => typeof value === "string"));
});
