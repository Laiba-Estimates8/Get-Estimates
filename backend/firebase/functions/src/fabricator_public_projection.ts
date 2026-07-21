import * as admin from "firebase-admin";
import {onDocumentWritten} from "firebase-functions/v2/firestore";

const db = admin.firestore();
const publicProfileBaseUrl = "https://getestimates.pk/profile/fabricator";

const preservedPublicFields = [
  "rating",
  "averageRating",
  "ratingValue",
  "reviewCount",
  "publicReviewStats",
  "homeownerReviewStats",
  "completedProjects",
  "completedJobs",
  "jobsCompleted",
  "projectsCount",
  "pastProjectsCount",
  "productsCount",
  "totalProducts",
  "totalViews",
  "views",
  "publicReviewsEnabled",
  "publicReviewsDailyCap",
  "publicReviewsDailyReceived",
  "publicReviewsDailyReceivedDate",
  "homeownerMessageInitiationEnabled",
  "fabricatorReplyEnabled",
  "subscriptionPublicStatus",
  "subscriptionPlanId",
  "subscriptionPlanLabel",
  "subscriptionPlanInterval",
  "subscriptionContactAdminRequired",
  "subscriptionEntitlementActive",
  "subscriptionEntitlementSource",
  "subscriptionStatusLabel",
  "subscriptionTrialEndsAt",
  "subscriptionCurrentPeriodEndAt",
  "subscriptionGraceEndsAt",
] as const;

function text(value: unknown): string {
  return String(value ?? "").trim();
}

function first(...values: unknown[]): string {
  for (const value of values) {
    const resolved = text(value);
    if (resolved) return resolved;
  }
  return "";
}

function isFabricator(data: Record<string, unknown>): boolean {
  const role = text(data.role).toLowerCase();
  const roles = Array.isArray(data.roles) ?
    data.roles.map((value) => text(value).toLowerCase()) : [];
  return role === "fabricator" || roles.includes("fabricator");
}

function slugify(value: string): string {
  return value
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, "-")
    .replace(/^-+|-+$/g, "")
    .slice(0, 56);
}

async function mirrorPublicProfile(uid: string): Promise<void> {
  const publicRef = db.collection("fabricators").doc(uid);
  const [userSnap, verificationSnap, publicSnap] = await Promise.all([
    db.collection("users").doc(uid).get(),
    db.collection("fabricators_verification").doc(uid).get(),
    publicRef.get(),
  ]);
  const user = (userSnap.data() ?? {}) as Record<string, unknown>;
  const verification = (verificationSnap.data() ?? {}) as Record<string, unknown>;
  const current = (publicSnap.data() ?? {}) as Record<string, unknown>;
  if (!isFabricator(user) && !verificationSnap.exists && !publicSnap.exists) return;

  const displayName = first(user.fullName, user.name, current.fullName, current.name);
  const businessName = first(
    verification.companyName,
    user.businessName,
    user.companyName,
    current.businessName,
    current.companyName,
  );
  const existingSlug = text(current.slug);
  const slugBase = slugify(businessName || displayName || "fabricator");
  const slug = existingSlug || `${slugBase || "fabricator"}-${uid.slice(-6).toLowerCase()}`;
  const verificationStatus = first(verification.status, user.verificationStatus).toLowerCase();

  const patch: Record<string, unknown> = {};
  for (const field of preservedPublicFields) {
    if (current[field] !== undefined && current[field] !== null) {
      patch[field] = current[field];
    }
  }
  Object.assign(patch, {
    uid,
    source: "server_public_projection",
    slug,
    shareUrl: `${publicProfileBaseUrl}/${slug}`,
    publicProfileEnabled: verificationStatus === "approved",
    createdAt: current.createdAt ?? admin.firestore.FieldValue.serverTimestamp(),
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  const optionalFields: Record<string, unknown> = {
    fullName: displayName,
    name: displayName,
    businessName,
    companyName: businessName,
    workCategoryCode: first(verification.workCategoryCode, user.workCategoryCode),
    workCategoryLabel: first(user.workCategoryLabel, current.workCategoryLabel),
    city: first(user.city, current.city),
    about: first(user.about, current.about),
    photoUrl: first(user.photoUrl, user.profileImageUrl, current.photoUrl),
    profileImageUrl: first(user.profileImageUrl, user.photoUrl, current.profileImageUrl),
    photoStoragePath: first(user.photoStoragePath, current.photoStoragePath),
  };
  for (const [key, value] of Object.entries(optionalFields)) {
    if (text(value)) patch[key] = value;
  }

  await publicRef.set(patch);
}

export const syncFabricatorPublicProjectionFromUser = onDocumentWritten(
  "users/{uid}",
  async (event) => mirrorPublicProfile(event.params.uid),
);

export const syncFabricatorPublicProjectionFromVerification = onDocumentWritten(
  "fabricators_verification/{uid}",
  async (event) => mirrorPublicProfile(event.params.uid),
);
