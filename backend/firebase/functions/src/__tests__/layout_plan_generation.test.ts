import assert from "node:assert/strict";
import test from "node:test";
import {readFileSync} from "node:fs";
import {join} from "node:path";
import {createRequire} from "node:module";
import {runInNewContext} from "node:vm";
import {AUTO_LAYOUT_VERSION_ID} from "../layout_plan_pdf";

const brief = {city: "Lahore", width: 35, depth: 70, unit: "ft", roadSide: "Not sure", floors: 2, bedrooms: 4, bathrooms: 3, kitchens: 1, parking: 1, household: 4};
class TestHttpsError extends Error {constructor(public code: string, message: string) {super(message);} }
type RecordData = Record<string, any>;
function harness(overrides: RecordData = {}, uploadFails = false, requestOverrides: RecordData = {}) {
  const request: RecordData = {ownerUid: "test-owner", status: "submitted", latestVersionId: "", brief: {...brief, ...overrides}, ...requestOverrides};
  const versions = new Map<string, RecordData>(), uploads: Array<{path: string, pdf: Buffer}> = [];
  const doc = (path: string): any => ({path, collection: (name: string) => ({doc: (id: string) => doc(path + "/" + name + "/" + id)})});
  const db = {
    doc,
    runTransaction: async (action: (t: any) => any) => action({
      get: async (ref: any) => ({exists: ref.path === "layout_plan_requests/test-plan" || versions.has(ref.path), data: () => ref.path === "layout_plan_requests/test-plan" ? request : versions.get(ref.path)}),
      update: (ref: any, data: RecordData) => {assert.equal(ref.path, "layout_plan_requests/test-plan"); Object.assign(request, data);},
      create: (ref: any, data: RecordData) => {assert.equal(versions.has(ref.path), false); versions.set(ref.path, data);},
    }),
  };
  const firestore = Object.assign(() => db, {FieldValue: {serverTimestamp: () => "server-time"}});
  const admin = {
    apps: [{}],
    firestore,
    storage: () => ({
      bucket: () => ({
        file: (path: string) => ({
          exists: async () => [false],
          save: async (pdf: Buffer) => {
            if (uploadFails) throw new Error("temporary storage failure");
            uploads.push({path, pdf});
          },
        }),
      }),
    }),
  };
  const compiled = join(__dirname, "..", "layout_plan_generation.js"), realRequire = createRequire(compiled);
  const output: RecordData = {};
  runInNewContext(readFileSync(compiled, "utf8"), {
    exports: output, module: {exports: output}, Buffer, require: (id: string) => {
      if (id === "firebase-admin") return admin;
      if (id === "firebase-functions") return {logger: {warn: () => {}, error: () => {}}};
      if (id === "firebase-functions/v2/firestore") return {onDocumentCreated: (_: any, handler: any) => handler};
      if (id === "firebase-functions/v2/https") return {HttpsError: TestHttpsError, onCall: (_: any, handler: any) => handler};
      return realRequire(id);
    },
  }, {filename: compiled});
  return {request, versions, uploads, trigger: () => output.autoGenerateHomeownerLayoutOnSubmit({data: {}, params: {planId: "test-plan"}}), call: (uid = "test-owner") => output.generateHomeownerLayoutConcept({auth: {uid, token: {firebase: {sign_in_provider: "phone"}}}, data: {requestId: "test-plan"}})};
}

test("supported create event delivers a private current-version PDF", async () => {
  const h = harness(); await h.trigger();
  assert.equal(h.request.status, "delivered"); assert.equal(h.request.latestVersionId, AUTO_LAYOUT_VERSION_ID);
  assert.equal(h.uploads.length, 1); assert.ok(h.uploads[0].pdf.subarray(0, 5).equals(Buffer.from("%PDF-")));
  assert.equal(h.uploads[0].path, `layout_plans/test-owner/test-plan/deliveries/${AUTO_LAYOUT_VERSION_ID}.pdf`);
  assert.equal(h.versions.size, 1);
});

test("unsupported callable leaves the saved brief under review without uploading or delivering a fake plan", async () => {
  const h = harness({width: 25, depth: 37});
  await assert.rejects(h.call(), (e: unknown) => e instanceof TestHttpsError && e.code === "failed-precondition" && e.message.includes("Manual space planning"));
  assert.equal(h.request.status, "under_review"); assert.equal(h.request.autoGeneration.status, "needs_review");
  assert.equal(h.request.brief.width, 25); assert.equal(h.request.latestVersionId, "");
  assert.equal(h.uploads.length, 0); assert.equal(h.versions.size, 0);
});

test("single-floor four-bedroom request delivers the matching program", async () => {
  const h = harness({floors: 1}); await h.trigger();
  assert.equal(h.request.status, "delivered");
  assert.equal(h.uploads.length, 1);
  const pdf = h.uploads[0].pdf.toString("ascii");
  assert.match(pdf, /\/Count 1/);
  assert.match(pdf, /Bedroom 4/);
  assert.match(pdf, /Drawing room/);
  assert.doesNotMatch(pdf, /\(Stair\)/);
});

test("permanent geometry failure acknowledges the create event instead of retrying forever", async () => {
  const h = harness({bedrooms: 6}); await h.trigger();
  assert.equal(h.request.status, "under_review"); assert.equal(h.request.autoGeneration.reason, "template_constraints");
  assert.equal(h.uploads.length, 0);
});

test("temporary storage failure stays retryable and cannot create a delivered version", async () => {
  const h = harness({}, true);
  await assert.rejects(h.trigger(), (e: unknown) => e instanceof TestHttpsError && e.code === "unavailable");
  assert.equal(h.request.status, "submitted"); assert.equal(h.request.autoGeneration.status, "failed");
  assert.equal(h.request.latestVersionId, ""); assert.equal(h.versions.size, 0);
});

test("existing delivered versions are preserved when the renderer changes", async () => {
  const h = harness({}, false, {status: "delivered", latestVersionId: "rule-based-concept-v3"}); await h.trigger();
  assert.equal(h.request.latestVersionId, "rule-based-concept-v3"); assert.equal(h.request.status, "delivered");
  assert.equal(h.uploads.length, 0); assert.equal(h.versions.size, 0);
});

test("a different owner cannot generate or mutate a saved request", async () => {
  const h = harness();
  await assert.rejects(h.call("other-owner"), (e: unknown) => e instanceof TestHttpsError && e.code === "permission-denied");
  assert.equal(h.request.status, "submitted"); assert.equal(h.uploads.length, 0);
});
