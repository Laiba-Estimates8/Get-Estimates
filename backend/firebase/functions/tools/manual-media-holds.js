"use strict";

const {createHash} = require("node:crypto");
const {parseArgs} = require("node:util");
const COLLECTION = "account_deletion_media_holds";
const POLICY = "published_media_90_day_retention";
const ROOTS = ["architect_designs", "architect_portfolio", "architect_projects"];
const hash = (value) => createHash("sha256").update(value).digest("hex");
function fail(code) { throw Object.assign(new Error(code), {operatorCode: code}); }
function canonical(value) {
  if (value === null || typeof value !== "object") return JSON.stringify(value);
  if (typeof value.toJSON === "function") return canonical(value.toJSON());
  if (Array.isArray(value)) return `[${value.map(canonical).join(",")}]`;
  return `{${Object.keys(value).sort().map(k => `${JSON.stringify(k)}:${canonical(value[k])}`).join(",")}}`;
}
function stamp(value) {
  if (!value || !Number.isInteger(value.seconds) || !Number.isInteger(value.nanoseconds)) fail("missing_version");
  return `${value.seconds}:${value.nanoseconds}`;
}
function runtimeBoundary(project, env) {
  if (project !== "get-estimates-pk") fail("project_not_allowed");
  if (Object.keys(env).some(k => /EMULATOR|FIRESTORE.*HOST|FIREBASE.*HOST/.test(k) && env[k])) fail("emulator_or_host_override");
}
function options(args) {
  const {values} = parseArgs({args, strict: true, allowPositionals: false, options: {
    project: {type: "string"}, action: {type: "string", default: "list"},
    "hold-hash": {type: "string"}, "expected-revision": {type: "string"},
    "operation-id": {type: "string"}, execute: {type: "boolean", default: false},
    "dry-run": {type: "boolean", default: false},
  }});
  if (!["list", "review"].includes(values.action)) fail("invalid_action");
  if (values.execute && (values["dry-run"] || values.action !== "review")) fail("invalid_execute");
  if (values.action === "review" && (!/^[a-f0-9]{64}$/.test(values["hold-hash"] || "") ||
      !/^[a-f0-9]{64}$/.test(values["expected-revision"] || "") ||
      !/^[a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12}$/.test(values["operation-id"] || ""))) fail("review_arguments_required");
  return values;
}
async function scan(db, collection, documentId, consume) {
  let cursor;
  for (;;) {
    let query = db.collection(collection).orderBy(documentId).limit(100);
    if (cursor) query = query.startAfter(cursor);
    const page = await query.get();
    if (page.empty) return;
    for (const doc of page.docs) await consume(doc);
    cursor = page.docs.at(-1);
  }
}
function describe(hold, products) {
  if (!hold.exists) fail("hold_missing");
  const data = hold.data();
  const {operatorReview, ...retention} = data;
  const contentRevision = hash(canonical({retention, products: products.docs
    .map(p => [p.id, stamp(p.updateTime)]).sort((a, b) => a[0].localeCompare(b[0]))}));
  const revision = hash(`${stamp(hold.updateTime)}:${contentRevision}`);
  const prefixes = data.preservedStoragePrefixes;
  const reviewable = data.status === "manual_review" && data.policy === POLICY &&
    Array.isArray(prefixes) && ROOTS.every(root => prefixes.includes(`${root}/${hold.id}/`)) &&
    products.docs.length > 0;
  return {holdHash: hash(hold.id), revision, contentRevision, products: products.docs.length,
    reviewable, outcome: operatorReview?.outcome === "reviewed_retained"
      ? operatorReview.contentRevision === contentRevision ? "reviewed_retained" : "review_required_inventory_changed"
      : "not_recorded"};
}
function planReview(hold, products, receipt, args) {
  const info = describe(hold, products);
  if (info.holdHash !== args["hold-hash"]) fail("hold_identity_mismatch");
  if (!info.reviewable) fail("hold_not_reviewable");
  const operationHash = hash(args["operation-id"]);
  if (receipt.exists) {
    const prior = receipt.data();
    if (prior.baseRevision !== args["expected-revision"] || prior.contentRevision !== info.contentRevision ||
        prior.outcome !== "reviewed_retained" || prior.operationHash !== operationHash || prior.policy !== POLICY ||
        prior.toolVersion !== 1 || hold.data().operatorReview?.operationHash !== operationHash) fail("operation_conflict");
    return {noop: true, info};
  }
  if (info.revision !== args["expected-revision"]) fail("stale_revision");
  return {noop: false, info, record: {outcome: "reviewed_retained", policy: POLICY,
    operationHash, baseRevision: info.revision, contentRevision: info.contentRevision,
    authenticationBoundary: "google_adc_iam", toolVersion: 1}};
}
async function review(db, ref, args, serverTimestamp) {
  const receiptRef = ref.collection("operator_reviews").doc(hash(args["operation-id"]));
  const read = async (get) => {
    const hold = await get(ref);
    const products = await get(ref.collection("products"));
    const receipt = await get(receiptRef);
    return planReview(hold, products, receipt, args);
  };
  if (!args.execute) {
    const plan = await read(ref => ref.get());
    return {...plan.info, mode: "dry-run", outcome: plan.noop ? "already_reviewed_retained" : "would_record_reviewed_retained"};
  }
  return db.runTransaction(async tx => {
    const plan = await read(ref => tx.get(ref));
    if (!plan.noop) {
      const record = {...plan.record, reviewedAt: serverTimestamp()};
      tx.create(receiptRef, record);
      // Never change status, prefixes, product inventory, gallery, or Storage.
      tx.update(ref, {operatorReview: record});
    }
    return {mode: "execute", holdHash: plan.info.holdHash,
      outcome: plan.noop ? "already_reviewed_retained" : "reviewed_retained"};
  });
}
async function connect(project, env = process.env, sdk = require("firebase-admin")) {
  runtimeBoundary(project, env);
  const credential = sdk.credential.applicationDefault();
  // Fail closed before reads; resource authorization is enforced by Google IAM.
  await credential.getAccessToken();
  return sdk.initializeApp({projectId: project, credential});
}
async function main() {
  const args = options(process.argv.slice(2));
  const admin = require("firebase-admin");
  const app = await connect(args.project);
  try {
    const db = app.firestore();
    let selected, count = 0;
    await scan(db, COLLECTION, admin.firestore.FieldPath.documentId(), async hold => {
      if (args.action === "review") {
        if (hash(hold.id) === args["hold-hash"]) { selected = hold.ref; count++; }
      } else {
        console.log(JSON.stringify(describe(hold, await hold.ref.collection("products").get())));
        count++;
      }
    });
    if (args.action === "review") {
      if (count !== 1) fail("hold_not_unique_or_missing");
      console.log(JSON.stringify(await review(db, selected, args, () => admin.firestore.FieldValue.serverTimestamp())));
    } else console.log(JSON.stringify({mode: "read-only", holds: count}));
  } finally { await app.delete(); }
}
function reportError(error) {
  // SDK messages can contain document paths, identifiers, or credentials.
  console.error(JSON.stringify({error: error.operatorCode || "operator_request_failed"}));
  process.exitCode = 1;
}
module.exports = {hash, canonical, stamp, options, runtimeBoundary, scan, describe, planReview, review, connect, reportError};
if (require.main === module) main().catch(reportError);
