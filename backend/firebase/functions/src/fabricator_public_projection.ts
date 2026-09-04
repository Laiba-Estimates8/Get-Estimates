import * as admin from "firebase-admin";
import {onDocumentWritten} from "firebase-functions/v2/firestore";
import {isProfessionalAccountRestricted, ProjectionAuditOptions} from "./professional_visibility";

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

export async function mirrorPublicProfile(uid: string, options: ProjectionAuditOptions = {}): Promise<void> {
  await db.runTransaction(async (transaction) => {
    const publicRef = db.collection("fabricators").doc(uid);
    const [userSnap, verificationSnap, publicSnap] = await transaction.getAll(
      db.collection("users").doc(uid),
      db.collection("fabricators_verification").doc(uid),
      publicRef,
    );
    const user = (userSnap.data() ?? {}) as Record<string, unknown>;
    if (!userSnap.exists) {
      options.onProjection?.(publicSnap.data() ?? {}, {});
      if (!options.dryRun && publicSnap.exists) transaction.delete(publicRef);
      return;
    }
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
      publicProfileEnabled: userSnap.exists && verificationStatus === "approved" &&
        !isProfessionalAccountRestricted(user.accountStatus),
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
      photoUrl: user.photoUrl ?? user.profileImageUrl ?? current.photoUrl,
      profileImageUrl: user.profileImageUrl ?? user.photoUrl ?? current.profileImageUrl,
      photoStoragePath: user.photoUrl === "" ? "" : first(user.photoStoragePath, current.photoStoragePath),
    };
    for (const [key, value] of Object.entries(optionalFields)) {
      if (text(value)) patch[key] = value;
    }

    options.onProjection?.(current, patch);
    if (!options.dryRun) transaction.set(publicRef, patch);
  });
}

export const syncFabricatorPublicProjectionFromUser = onDocumentWritten(
  "users/{uid}",
  async (event) => mirrorPublicProfile(event.params.uid),
);

export const syncFabricatorPublicProjectionFromVerification = onDocumentWritten(
  "fabricators_verification/{uid}",
  async (event) => mirrorPublicProfile(event.params.uid),
);
