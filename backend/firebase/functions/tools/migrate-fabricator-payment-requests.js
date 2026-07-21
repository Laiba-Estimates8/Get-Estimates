#!/usr/bin/env node
/** Validates legacy manual payment requests against the server catalog. */

"use strict";

const admin = require("firebase-admin");

function initAdmin() {
  if (!admin.apps.length) {
    admin.initializeApp({
      projectId: process.env.GCLOUD_PROJECT ||
        process.env.GOOGLE_CLOUD_PROJECT ||
        "get-estimates-pk",
    });
  }
  return admin.firestore();
}

function text(value) {
  return String(value || "").trim();
}

async function main() {
  const dryRun = process.argv.includes("--dry-run");
  const execute = process.argv.includes("--execute");
  if (dryRun === execute) throw new Error("Specify exactly one of --dry-run or --execute.");

  const db = initAdmin();
  const catalogSnap = await db.collection("app_config").doc("subscription_catalog").get();
  const catalog = catalogSnap.data() || {};
  const plans = (catalog.fabricator && catalog.fabricator.plans) || {};
  const requests = await db.collection("fabricator_subscription_payment_requests").get();
  const stats = {scanned: 0, valid: 0, quarantined: 0, unchanged: 0};

  for (const request of requests.docs) {
    stats.scanned += 1;
    const data = request.data() || {};
    const status = text(data.status).toLowerCase();
    if (!["pending", "submitted", "rejected", "approved"].includes(status)) {
      stats.unchanged += 1;
      continue;
    }
    const planId = text(data.planId);
    const plan = plans[planId];
    const amount = Number(plan && plan.pricePkr);
    const interval = text(plan && plan.interval).toLowerCase() === "yearly" ? "yearly" : "monthly";
    const existingAmount = Number(data.amountPkr);
    const existingInterval = text(data.planInterval).toLowerCase();
    const proofStoragePath = text(data.paymentProofImagePath);
    const amountMatches = !Number.isFinite(existingAmount) ||
      Math.trunc(existingAmount) === Math.trunc(amount);
    const intervalMatches = !existingInterval || existingInterval === interval;
    const proofPathMatches = proofStoragePath.startsWith(
      `fabricators/subscriptions/payment_proofs/${text(data.ownerUid || data.fabricatorId)}/`,
    );
    const valid = Boolean(plan) &&
      Number.isFinite(amount) &&
      amount >= 0 &&
      amountMatches &&
      intervalMatches &&
      proofPathMatches;
    const invalidReasons = [
      !plan || !Number.isFinite(amount) || amount < 0 ? "invalid_catalog_plan" : "",
      !amountMatches ? "amount_mismatch" : "",
      !intervalMatches ? "interval_mismatch" : "",
      !proofPathMatches ? "invalid_proof_storage_path" : "",
    ].filter(Boolean);
    const patch = valid ? {
      planLabel: text(plan.label) || planId,
      planInterval: interval,
      billingCycleMonths: interval === "yearly" ? 12 : 1,
      amountPkr: Math.trunc(amount),
      planSnapshot: {
        planId,
        label: text(plan.label) || planId,
        interval,
        billingCycleMonths: interval === "yearly" ? 12 : 1,
        amountPkr: Math.trunc(amount),
        catalogUpdatedAt: catalog.updatedAt || null,
      },
      status: status === "rejected" ? "rejected" : status === "approved" ? "approved" : "submitted",
      revision: Math.max(1, Math.trunc(Number(data.revision) || 1)),
      paymentProofImageUrl: admin.firestore.FieldValue.delete(),
      migrationStatus: "validated",
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    } : {
      status: "quarantined",
      revision: Math.max(1, Math.trunc(Number(data.revision) || 1)),
      quarantineReason: invalidReasons.join(",") || "manual_review_required",
      paymentProofImageUrl: admin.firestore.FieldValue.delete(),
      migrationStatus: "manual_review_required",
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    };
    if (valid) stats.valid += 1;
    else stats.quarantined += 1;
    if (execute) await request.ref.set(patch, {merge: true});
    console.log(JSON.stringify({requestId: request.id, valid, planId}));
  }
  console.log(JSON.stringify({mode: execute ? "execute" : "dry-run", ...stats}, null, 2));
}

main().catch((error) => {
  console.error(error instanceof Error ? error.message : String(error));
  process.exitCode = 1;
});
