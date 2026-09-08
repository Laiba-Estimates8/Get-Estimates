"use strict";
const test = require("node:test");
const assert = require("node:assert/strict");
const {options, runtimeBoundary, connect, describe, review, hash} = require("./manual-media-holds");
const {compare} = require("./audit-trial-anchor");

// In-memory Firestore boundary: no SDK, network, or emulator is started.
function fixture() {
  const records = new Map(), writes = [];
  let tick = 1, deny = false, denyWrite = false;
  const path = "account_deletion_media_holds/private-owner";
  const put = (path, data) => records.set(path, {data: structuredClone(data), updateTime: {seconds: 10, nanoseconds: tick++}});
  const snapshot = path => ({id: path.split("/").at(-1), exists: records.has(path),
    updateTime: records.get(path)?.updateTime, data: () => records.get(path)?.data});
  const get = async ref => {
    if (deny) throw new Error("IAM permission denied with private details");
    if (!ref.query) return snapshot(ref.path);
    return {docs: [...records.keys()].filter(p => p.startsWith(ref.path + "/") &&
      p.slice(ref.path.length + 1).split("/").length === 1).map(snapshot)};
  };
  const ref = path => ({path, get() { return get(this); }, collection(name) {
    return {path: `${path}/${name}`, query: true, get() { return get(this); }, doc(id) {return ref(`${path}/${name}/${id}`);}};
  }});
  const db = {runTransaction: async fn => {
    const staged = [];
    const result = await fn({get, create: (r, d) => staged.push(["create", r.path, d]),
      update: (r, d) => staged.push(["update", r.path, d])});
    if (deny || denyWrite) throw new Error("IAM denied");
    for (const [kind, p, d] of staged) {
      if (kind === "create" && records.has(p)) throw new Error("already exists");
      put(p, kind === "update" ? {...records.get(p).data, ...d} : d);
    }
    writes.push(...staged);
    return result;
  }};
  put(path, {status: "manual_review", policy: "published_media_90_day_retention",
    preservedStoragePrefixes: ["architect_designs", "architect_portfolio", "architect_projects"].map(r => `${r}/private-owner/`),
    lastInventoryAt: {seconds: 1, nanoseconds: 1}});
  put(`${path}/products/private-product`, {productPath: "inspiration_gallery/private-product"});
  const hold = ref(path);
  const args = async () => ({action: "review", "hold-hash": hash("private-owner"),
    "expected-revision": describe(await hold.get(), await hold.collection("products").get()).revision,
    "operation-id": "12345678-1234-1234-1234-123456789abc", execute: true});
  return {db, hold, args, put, records, writes, path, deny: () => {deny = true;}, denyWrite: () => {denyWrite = true;}};
}

test("CLI defaults to dry run; unknown roles, release/delete, and ambiguous execute fail", () => {
  assert.equal(options(["--project", "get-estimates-pk"]).execute, false);
  for (const args of [["--role", "admin"], ["--action", "release"], ["--action", "delete"],
    ["--execute"], ["--action", "review"], ["--execute", "--dry-run"]]) assert.throws(() => options(args));
});
test("operator boundary pins project and rejects emulator/auth emulator routing", () => {
  runtimeBoundary("get-estimates-pk", {});
  for (const project of [undefined, "", "other"]) assert.throws(() => runtimeBoundary(project, {}));
  for (const key of ["FIRESTORE_EMULATOR_HOST", "FIREBASE_AUTH_EMULATOR_HOST", "FIRESTORE_HOST"]) {
    assert.throws(() => runtimeBoundary("get-estimates-pk", {[key]: "localhost:8080"}));
  }
});
test("ADC authentication failure cannot initialize app or fall back to a client identity", async () => {
  let initialized = false;
  const sdk = {credential: {applicationDefault: () => ({getAccessToken: async () => {throw new Error("denied");}})},
    initializeApp: () => {initialized = true;}};
  await assert.rejects(connect("get-estimates-pk", {}, sdk));
  assert.equal(initialized, false);
});
test("only successfully authenticated explicit ADC is passed to Admin SDK", async () => {
  const credential = {getAccessToken: async () => ({access_token: "never-printed"})};
  const sdk = {credential: {applicationDefault: () => credential}, initializeApp: config => config};
  assert.deepEqual(await connect("get-estimates-pk", {}, sdk), {projectId: "get-estimates-pk", credential});
});
test("IAM read denial fails closed without writes", async () => {
  const f = fixture(), args = await f.args(); f.deny();
  await assert.rejects(review(f.db, f.hold, args, () => "timestamp"));
  assert.equal(f.writes.length, 0);
});
test("IAM write denial cannot report success or leave a partial review", async () => {
  const f = fixture(), args = await f.args(); f.denyWrite();
  await assert.rejects(review(f.db, f.hold, args, () => "timestamp"));
  assert.equal(f.writes.length, 0);
  assert.equal(f.records.get(f.path).data.operatorReview, undefined);
});
test("dry run validates but never enters a write transaction", async () => {
  const f = fixture(), args = {...await f.args(), execute: false};
  f.db.runTransaction = () => assert.fail("dry run transaction");
  const result = await review(f.db, f.hold, args, () => assert.fail("timestamp write"));
  assert.equal(result.outcome, "would_record_reviewed_retained");
  assert.equal(f.writes.length, 0);
  assert.doesNotMatch(JSON.stringify(result), /private-owner|private-product|private-media-url/);
});
test("execute only acknowledges retention; identical retry is a no-op", async () => {
  const f = fixture(), args = await f.args(), before = structuredClone(f.records.get(f.path).data);
  assert.equal((await review(f.db, f.hold, args, () => "timestamp")).outcome, "reviewed_retained");
  const {operatorReview, ...after} = f.records.get(f.path).data;
  assert.deepEqual(after, before);
  assert.equal(operatorReview.outcome, "reviewed_retained");
  assert.equal(f.writes.length, 2);
  assert.equal((await review(f.db, f.hold, args, () => assert.fail("retry write"))).outcome, "already_reviewed_retained");
  assert.equal(f.writes.length, 2);
  assert.ok(f.writes.every(w => w[1] === f.path || w[1].startsWith(`${f.path}/operator_reviews/`)));
});
test("parent nanosecond update invalidates expected revision", async () => {
  const f = fixture(), args = await f.args();
  f.put(f.path, f.records.get(f.path).data);
  await assert.rejects(review(f.db, f.hold, args, () => "timestamp"), /stale_revision/);
  assert.equal(f.writes.length, 0);
});
test("inventory changes, additions, and removals invalidate review even without parent change", async () => {
  for (const change of [f => f.put(`${f.path}/products/private-product`, {snapshot: {changed: true}}),
    f => f.put(`${f.path}/products/second`, {}), f => f.records.delete(`${f.path}/products/private-product`)]) {
    const f = fixture(), args = await f.args(); change(f);
    await assert.rejects(review(f.db, f.hold, args, () => "timestamp"), /stale_revision|hold_not_reviewable/);
    assert.equal(f.writes.length, 0);
  }
});
test("idempotency key cannot be reused with different revision or changed inventory", async () => {
  const f = fixture(), args = await f.args();
  await review(f.db, f.hold, args, () => "timestamp");
  await assert.rejects(review(f.db, f.hold, {...args, "expected-revision": "0".repeat(64)}, () => "timestamp"), /operation_conflict/);
  f.put(`${f.path}/products/second`, {});
  assert.equal(describe(await f.hold.get(), await f.hold.collection("products").get()).outcome, "review_required_inventory_changed");
  await assert.rejects(review(f.db, f.hold, args, () => "timestamp"), /operation_conflict/);
  assert.equal(f.writes.length, 2);
});
test("a second operator with the old revision cannot overwrite the first review", async () => {
  const f = fixture(), args = await f.args();
  await review(f.db, f.hold, args, () => "timestamp");
  await assert.rejects(review(f.db, f.hold, {...args, "operation-id": "22345678-1234-1234-1234-123456789abc"},
    () => "timestamp"), /stale_revision/);
  assert.equal(f.writes.length, 2);
});
test("changed policy, status, missing hold, or incomplete retained roots fail closed", async () => {
  for (const change of [{policy: "delete"}, {status: "released"}, {preservedStoragePrefixes: []}, null]) {
    const f = fixture(), args = await f.args();
    if (change) f.put(f.path, {...f.records.get(f.path).data, ...change}); else f.records.delete(f.path);
    await assert.rejects(review(f.db, f.hold, args, () => "timestamp"), /hold_not_reviewable|hold_missing/);
    assert.equal(f.writes.length, 0);
  }
});
test("review cannot be applied to another hold reference", async () => {
  const f = fixture(), args = {...await f.args(), "hold-hash": "0".repeat(64)};
  await assert.rejects(review(f.db, f.hold, args, () => "timestamp"), /hold_identity_mismatch/);
  assert.equal(f.writes.length, 0);
});
test("CLI errors redact raw arguments; trial execute is unavailable", () => {
  const {spawnSync} = require("node:child_process"), path = require("node:path");
  for (const [file, args] of [["manual-media-holds.js", ["--private-owner-email=secret@example.invalid"]],
    ["audit-trial-anchor.js", ["--execute"]]]) {
    const result = spawnSync(process.execPath, [path.join(__dirname, file), ...args], {encoding: "utf8"});
    assert.equal(result.status, 1);
    assert.equal(result.stdout, "");
    assert.equal(JSON.parse(result.stderr).error, "operator_request_failed");
    assert.doesNotMatch(result.stderr, /secret|example|private-owner/);
  }
});
const ts = n => ({toMillis: () => n});
test("trial audit uses trialStartedAt, Auth creation, source, and initialization evidence", () => {
  const data = {trialAnchorAt: ts(1134), trialStartedAt: ts(1134), trialEndsAt: ts(7862401134),
    trialAnchorSource: "users.createdAt"};
  const events = [{eventType: "trial_initialized", metadata: {
    trialStartedAt: new Date(1134).toISOString(), trialEndsAt: new Date(7862401134).toISOString()}}];
  const result = compare(data, new Date(0).toISOString(), {createdAt: ts(5638948)}, events);
  assert.equal(result.finding, "legacy_user_creation_anchor");
  assert.equal(result.anchorDeltaAuthSeconds, 1.134);
  assert.equal(result.trialStartsAtPresent, false);
  assert.equal(result.currentUserCreatedMatchesAnchor, false);
  assert.equal(compare(data, new Date(0).toISOString(), {}, []).finding, "requires_manual_review");
});
test("trial missing values and tolerance boundary are not silently coerced", () => {
  assert.equal(compare({}, new Date(0).toISOString(), {}, []).finding, "missing_or_invalid_anchor");
  for (const [anchor, expected] of [[999, false], [1000, true], [-1000, true]]) {
    assert.equal(compare({trialAnchorAt: ts(anchor)}, new Date(0).toISOString(), {}, []).mismatch, expected);
  }
  assert.throws(() => compare({}, "invalid", {}, []));
});
