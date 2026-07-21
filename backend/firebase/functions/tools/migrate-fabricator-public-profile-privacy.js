#!/usr/bin/env node
/**
 * Moves legacy Fabricator KYC fields out of public profile documents.
 *
 * Usage from backend/firebase/functions:
 *   node tools/migrate-fabricator-public-profile-privacy.js --dry-run
 *   node tools/migrate-fabricator-public-profile-privacy.js --execute
 *   node tools/migrate-fabricator-public-profile-privacy.js --enable-public-reads
 */

"use strict";

const admin = require("firebase-admin");

const PRIVATE_FIELD_MAP = Object.freeze({
  companyPersonName: "companyPersonName",
  ownerName: "companyPersonName",
  ntnNumber: "ntnNumber",
  contactPersonName: "contactPersonName",
  contactPersonMobileNumber: "contactPersonMobileNumber",
  phoneNumber: "contactPersonMobileNumber",
  phone: "contactPersonMobileNumber",
  email: "email",
  businessLocation: "businessLocation",
  businessAddress: "businessLocation",
  legalDocuments: "registrationDocuments",
  licenseStoragePath: "licenseStoragePath",
  licenseFileName: "licenseFileName",
  kycStatus: "status",
  verificationStatus: "status",
  verifiedAt: "verifiedAt",
});

const SAFE_PUBLIC_FIELDS = new Set([
  "uid", "source", "slug", "shareUrl", "publicProfileEnabled",
  "fullName", "name", "businessName", "companyName",
  "workCategoryCode", "workCategoryLabel", "city", "about",
  "photoUrl", "profileImageUrl", "photoStoragePath",
  "rating", "averageRating", "ratingValue", "reviewCount",
  "publicReviewStats", "homeownerReviewStats", "completedProjects",
  "completedJobs", "jobsCompleted", "projectsCount", "pastProjectsCount",
  "productsCount", "totalProducts", "totalViews", "views",
  "publicReviewsEnabled", "publicReviewsDailyCap",
  "publicReviewsDailyReceived", "publicReviewsDailyReceivedDate",
  "homeownerMessageInitiationEnabled", "fabricatorReplyEnabled",
  "subscriptionPublicStatus", "subscriptionPlanId", "subscriptionPlanLabel",
  "subscriptionPlanInterval", "subscriptionContactAdminRequired",
  "subscriptionEntitlementActive", "subscriptionEntitlementSource",
  "subscriptionStatusLabel", "subscriptionTrialEndsAt",
  "subscriptionCurrentPeriodEndAt", "subscriptionGraceEndsAt",
  "createdAt", "updatedAt", "privacyMigrationVersion",
]);

function initAdmin() {
  if (!admin.apps.length) {
    const projectId = process.env.GCLOUD_PROJECT ||
      process.env.GOOGLE_CLOUD_PROJECT ||
      "get-estimates-pk";
    const storageBucket = process.env.FIREBASE_STORAGE_BUCKET ||
      `${projectId}.firebasestorage.app`;
    admin.initializeApp({projectId, storageBucket});
  }
  return {
    db: admin.firestore(),
    bucket: admin.storage().bucket(),
  };
}

function isPresent(value) {
  if (value == null) return false;
  if (typeof value === "string") return value.trim().length > 0;
  if (Array.isArray(value)) return value.length > 0;
  return true;
}

function storagePathFromUrl(value, bucketName) {
  if (!isPresent(value)) return null;
  const raw = String(value).trim();
  if (raw.startsWith(`gs://${bucketName}/`)) {
    return raw.slice(`gs://${bucketName}/`.length);
  }
  try {
    const url = new URL(raw);
    if (url.hostname === "firebasestorage.googleapis.com") {
      const match = url.pathname.match(/^\/v0\/b\/([^/]+)\/o\/(.+)$/);
      if (match && decodeURIComponent(match[1]) === bucketName) {
        return decodeURIComponent(match[2]);
      }
    }
    if (url.hostname === "storage.googleapis.com") {
      const prefix = `/${bucketName}/`;
      if (url.pathname.startsWith(prefix)) {
        return decodeURIComponent(url.pathname.slice(prefix.length));
      }
    }
  } catch (_) {
    return null;
  }
  return null;
}

function storagePathsFrom(data, bucketName) {
  const paths = new Set();
  if (isPresent(data.licenseStoragePath)) paths.add(String(data.licenseStoragePath));
  const documents = [
    ...(Array.isArray(data.legalDocuments) ? data.legalDocuments : []),
    ...(Array.isArray(data.registrationDocuments) ? data.registrationDocuments : []),
  ];
  for (const document of documents) {
    if (document && typeof document === "object") {
      const path = document.storagePath || document.path;
      if (isPresent(path)) paths.add(String(path));
      const urlPath = storagePathFromUrl(
        document.downloadUrl || document.url,
        bucketName,
      );
      if (urlPath) paths.add(urlPath);
    } else {
      const urlPath = storagePathFromUrl(document, bucketName);
      if (urlPath) paths.add(urlPath);
    }
  }
  const legacyUrls = [
    data.licenseUrl,
    ...(Array.isArray(data.legalDocumentUrls) ? data.legalDocumentUrls : []),
  ];
  for (const value of legacyUrls) {
    const path = storagePathFromUrl(value, bucketName);
    if (path) paths.add(path);
  }
  return [...paths];
}

function normalizedVerificationStatus(...values) {
  const normalizedValues = [];
  for (const value of values) {
    if (!isPresent(value)) continue;
    const normalized = String(value).trim().toLowerCase();
    if (normalized) normalizedValues.push(normalized);
  }
  if (normalizedValues.some((value) => value === "approved" || value === "verified")) {
    return "approved";
  }
  return normalizedValues[0] || "not_submitted";
}

async function revokeDownloadToken(bucket, path, execute) {
  if (!execute) return {path, result: "would-inspect"};
  const file = bucket.file(path);
  const [exists] = await file.exists();
  if (!exists) return {path, result: "missing"};
  const [metadata] = await file.getMetadata();
  const custom = {...(metadata.metadata || {})};
  if (!("firebaseStorageDownloadTokens" in custom)) {
    return {path, result: "already-private"};
  }
  delete custom.firebaseStorageDownloadTokens;
  if (execute) {
    await file.setMetadata({metadata: custom});
    const [verifiedMetadata] = await file.getMetadata();
    if (verifiedMetadata.metadata?.firebaseStorageDownloadTokens) {
      throw new Error(`Download token revocation failed for ${path}.`);
    }
  }
  return {path, result: execute ? "revoked" : "would-revoke"};
}

async function findPublicProfileViolations(db) {
  const snapshot = await db.collection("fabricators").get();
  const violations = [];
  for (const profile of snapshot.docs) {
    const forbidden = Object.keys(profile.data() || {})
      .filter((key) => !SAFE_PUBLIC_FIELDS.has(key));
    if (forbidden.length > 0) {
      violations.push({uid: profile.id, forbidden});
    }
  }
  return violations;
}

async function main() {
  const dryRun = process.argv.includes("--dry-run");
  const execute = process.argv.includes("--execute");
  const enablePublicReads = process.argv.includes("--enable-public-reads");
  if ([dryRun, execute, enablePublicReads].filter(Boolean).length !== 1) {
    throw new Error(
      "Specify exactly one of --dry-run, --execute, or --enable-public-reads.",
    );
  }

  const {db, bucket} = initAdmin();
  const rolloutRef = db.collection("app_config").doc("fabricator_public_profile_rollout");
  if (enablePublicReads) {
    const violations = await findPublicProfileViolations(db);
    if (violations.length > 0) {
      throw new Error(
        `Public profile validation failed: ${JSON.stringify(violations)}`,
      );
    }
    await rolloutRef.set({
      publicReadsEnabled: true,
      migrationVersion: 1,
      maintenanceCompletedAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    }, {merge: true});
    console.log(JSON.stringify({mode: "enable-public-reads", violations: 0}, null, 2));
    return;
  }
  if (execute) {
    await rolloutRef.set({
      publicReadsEnabled: false,
      migrationVersion: 1,
      maintenanceStartedAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    }, {merge: true});
  }
  const profiles = await db.collection("fabricators").get();
  const stats = {
    scanned: 0,
    affected: 0,
    privateWrites: 0,
    publicScrubs: 0,
    tokenRevocations: 0,
    missingFiles: 0,
  };

  for (const profile of profiles.docs) {
    stats.scanned += 1;
    const data = profile.data() || {};
    const forbidden = Object.keys(data).filter((key) => !SAFE_PUBLIC_FIELDS.has(key));

    const privateRef = db.collection("fabricators_verification").doc(profile.id);
    const [privateSnap, userSnap] = await Promise.all([
      privateRef.get(),
      db.collection("users").doc(profile.id).get(),
    ]);
    const privateData = privateSnap.data() || {};
    const userData = userSnap.data() || {};
    const privatePatch = {};
    for (const [source, target] of Object.entries(PRIVATE_FIELD_MAP)) {
      if (!isPresent(privateData[target]) && isPresent(data[source])) {
        const value = data[source];
        privatePatch[target] = target === "status" && value === "verified" ?
          "approved" : value;
      }
    }
    privatePatch.uid = profile.id;
    privatePatch.fabricatorId = profile.id;
    privatePatch.updatedAt = admin.firestore.FieldValue.serverTimestamp();
    privatePatch.migrationSource = "public_profile_privacy_v1";
    stats.privateWrites += 1;
    if (execute) await privateRef.set(privatePatch, {merge: true});

    const verificationStatus = normalizedVerificationStatus(
      privateData.status,
      privatePatch.status,
      userData.verificationStatus,
      userData.accountStatus,
      data.verificationStatus,
      data.kycStatus,
    );
    const expectedPublicEnabled = verificationStatus === "approved";
    if (forbidden.length > 0 || data.publicProfileEnabled !== expectedPublicEnabled) {
      stats.affected += 1;
    }
    const publicPatch = {};
    for (const field of forbidden) {
      publicPatch[field] = admin.firestore.FieldValue.delete();
    }
    publicPatch.uid = profile.id;
    publicPatch.publicProfileEnabled = expectedPublicEnabled;
    publicPatch.updatedAt = admin.firestore.FieldValue.serverTimestamp();
    publicPatch.privacyMigrationVersion = 1;
    stats.publicScrubs += 1;
    if (execute) await profile.ref.update(publicPatch);

    for (const path of storagePathsFrom(data, bucket.name)) {
      const result = await revokeDownloadToken(bucket, path, execute);
      if (
        result.result === "revoked" ||
        result.result === "would-revoke" ||
        result.result === "would-inspect"
      ) {
        stats.tokenRevocations += 1;
      } else if (result.result === "missing") {
        stats.missingFiles += 1;
      }
    }

    console.log(JSON.stringify({uid: profile.id, forbidden, privateFields: Object.keys(privatePatch)}));
  }

  if (execute) {
    const violations = await findPublicProfileViolations(db);
    if (violations.length > 0) {
      throw new Error(
        `Public profile validation failed: ${JSON.stringify(violations)}`,
      );
    }
    await rolloutRef.set({
      publicReadsEnabled: false,
      migrationVersion: 1,
      migrationValidatedAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    }, {merge: true});
  }

  console.log(JSON.stringify({mode: execute ? "execute" : "dry-run", ...stats}, null, 2));
}

main().catch((error) => {
  console.error(error instanceof Error ? error.message : String(error));
  process.exitCode = 1;
});
