"use strict";

const {parseArgs} = require("node:util");
const {connect, hash, scan, reportError} = require("./manual-media-holds");
const millis = value => {
  try { const n = value?.toMillis?.(); return Number.isFinite(n) ? n : null; } catch (_) { return null; }
};
function compare(data, authCreated, user, events) {
  const auth = Date.parse(authCreated);
  if (!Number.isFinite(auth)) throw new Error("invalid_auth_creation");
  const anchor = millis(data.trialAnchorAt), started = millis(data.trialStartedAt), end = millis(data.trialEndsAt);
  const delta = value => value === null ? null : Math.round((value - auth) * 1000) / 1000000;
  const eq = (a, b) => a !== null && b !== null && a === b;
  const source = ["users.createdAt", "firebase_auth.creationTime"].includes(data.trialAnchorSource)
    ? data.trialAnchorSource : "other_or_missing";
  const initialized = events.filter(e => e.eventType === "trial_initialized");
  const eventStartMatches = initialized.some(e => eq(Date.parse(e.metadata?.trialStartedAt), anchor));
  const eventEndMatches = initialized.some(e => eq(Date.parse(e.metadata?.trialEndsAt), end));
  const mismatch = anchor !== null && Math.abs(anchor - auth) >= 1000;
  return {
    source, mismatch, anchorDeltaAuthSeconds: delta(anchor), trialStartedDeltaAuthSeconds: delta(started),
    trialEndsDeltaAuthSeconds: delta(end), recordCreatedDeltaAuthSeconds: delta(millis(data.createdAt)),
    currentUserCreatedDeltaAuthSeconds: delta(millis(user.createdAt)),
    trialStartedMatchesAnchor: eq(started, anchor), currentUserCreatedMatchesAnchor: eq(millis(user.createdAt), anchor),
    trialStartsAtPresent: data.trialStartsAt != null, initializationEvents: initialized.length,
    eventStartMatches, eventEndMatches,
    legacyAutoSeedEvidence: initialized.some(e => e.note === "Subscription record auto-created from users.createdAt."),
    finding: anchor === null ? "missing_or_invalid_anchor" : !mismatch ? "within_tolerance" :
      source === "users.createdAt" && eq(started, anchor) && eventStartMatches && eventEndMatches
        ? "legacy_user_creation_anchor" : "requires_manual_review",
  };
}
async function main() {
  const {values} = parseArgs({strict: true, allowPositionals: false, options: {
    project: {type: "string"}, "id-hash": {type: "string"},
  }});
  if (values["id-hash"] && !/^[a-f0-9]{12}$/.test(values["id-hash"])) throw new Error("invalid_hash");
  const admin = require("firebase-admin"), app = await connect(values.project);
  try {
    const db = app.firestore();
    const totals = {scanned: 0, selected: 0, mismatches: 0, unavailableAuth: 0, invalidAnchors: 0};
    await scan(db, "fabricator_subscriptions", admin.firestore.FieldPath.documentId(), async doc => {
      totals.scanned++;
      const idHash = hash(doc.id).slice(0, 12);
      if (values["id-hash"] && idHash !== values["id-hash"]) return;
      totals.selected++;
      let auth;
      try { auth = await app.auth().getUser(doc.id); } catch (error) {
        if (error.code !== "auth/user-not-found") throw error;
        totals.unavailableAuth++;
        console.log(JSON.stringify({idHash, finding: "auth_user_missing"})); return;
      }
      const user = await db.collection("users").doc(doc.id).get();
      const events = await doc.ref.collection("events").get();
      const result = compare(doc.data(), auth.metadata.creationTime, user.data() || {}, events.docs.map(e => e.data()));
      if (result.mismatch) totals.mismatches++;
      if (result.finding === "missing_or_invalid_anchor") totals.invalidAnchors++;
      if (result.mismatch || values["id-hash"] || result.finding === "missing_or_invalid_anchor") {
        console.log(JSON.stringify({idHash, ...result}));
      }
    });
    if (values["id-hash"] && totals.selected !== 1) throw new Error("target_not_unique_or_missing");
    console.log(JSON.stringify({mode: "read-only", totals}));
  } finally { await app.delete(); }
}
module.exports = {compare};
if (require.main === module) main().catch(reportError);
