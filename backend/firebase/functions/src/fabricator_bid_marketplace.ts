import * as admin from "firebase-admin";
import * as functions from "firebase-functions/v1";

import {resolveWorkCategoryCode} from "./bid_project_taxonomy";
import {assertFabricatorMarketplaceAccess, requireVerifiedApp} from "./fabricator_access_policy";

if (!admin.apps.length) {
  admin.initializeApp();
}

const db = admin.firestore();
const openBidLimit = 40;
const queryLimit = 80;

function trimOrEmpty(value: unknown): string {
  return typeof value === "string" ? value.trim() : "";
}

function normalizeCity(value: unknown): string {
  return trimOrEmpty(value).toUpperCase().replace(/\s+/g, " ");
}

function cityFromData(data: Record<string, unknown>): string {
  const homeownerCityNormalized = trimOrEmpty(data.homeownerCityNormalized);
  if (homeownerCityNormalized) {
    return normalizeCity(homeownerCityNormalized);
  }

  for (const key of ["homeownerCity", "city", "location", "address"]) {
    const value = trimOrEmpty(data[key]);
    if (value) {
      return normalizeCity(value);
    }
  }

  return "";
}

function toMillis(value: unknown): number | null {
  if (value instanceof admin.firestore.Timestamp) {
    return value.toMillis();
  }
  if (value instanceof Date) {
    return value.getTime();
  }
  return null;
}

function isOpenBidProject(data: Record<string, unknown>, now: Date): boolean {
  const acceptedResponseId = trimOrEmpty(data.acceptedResponseId);
  if (acceptedResponseId) {
    return false;
  }

  const status = trimOrEmpty(data.status).toLowerCase() || "live";
  if (status === "closed" || status === "cancelled") {
    return false;
  }

  const expiresAtMillis = toMillis(data.expiresAt);
  if (expiresAtMillis !== null && expiresAtMillis <= now.getTime()) {
    return false;
  }

  return true;
}

function bidBudgetPkr(data: Record<string, unknown>): number {
  const payload = data.estimatePayload;
  if (payload && typeof payload === "object" && !Array.isArray(payload)) {
    const estimatePayload = payload as Record<string, unknown>;
    const budgetPkr = estimatePayload.budgetPkr;
    if (typeof budgetPkr === "number") {
      return Math.round(budgetPkr);
    }

    const totalBudget = estimatePayload.totalBudget;
    if (typeof totalBudget === "number") {
      return Math.round(totalBudget);
    }

    const windowEstimates = estimatePayload.windowEstimates;
    if (Array.isArray(windowEstimates)) {
      const total = windowEstimates.reduce((sum, entry) => {
        if (!entry || typeof entry !== "object" || Array.isArray(entry)) {
          return sum;
        }
        const rowTotal = (entry as Record<string, unknown>).total;
        return typeof rowTotal === "number" ? sum + rowTotal : sum;
      }, 0);
      if (total > 0) {
        return Math.round(total);
      }
    }
  }

  return typeof data.estimatedAmountByApp === "number" ?
    Math.round(data.estimatedAmountByApp) :
    0;
}

function asPlainMap(value: unknown): Record<string, unknown> {
  if (!value || typeof value !== "object" || Array.isArray(value)) {
    return {};
  }
  return JSON.parse(JSON.stringify(value)) as Record<string, unknown>;
}

function ensureAuthenticatedCaller(
  context: functions.https.CallableContext,
): string {
  const uid = trimOrEmpty(context.auth?.uid);
  if (!uid) {
    throw new functions.https.HttpsError(
      "unauthenticated",
      "You must be signed in to load marketplace bids.",
    );
  }
  return uid;
}

async function loadAccessProfile(uid: string): Promise<{
  cityNormalized: string;
  workCategoryCode: string;
}> {
  const [userSnap, fabricatorSnap] = await Promise.all([
    db.collection("users").doc(uid).get(),
    db.collection("fabricators").doc(uid).get(),
  ]);

  const userData = (userSnap.data() || {}) as Record<string, unknown>;
  const fabricatorData = (fabricatorSnap.data() || {}) as Record<string, unknown>;

  return {
    cityNormalized: cityFromData(userData) || cityFromData(fabricatorData),
    workCategoryCode:
      resolveWorkCategoryCode(userData) || resolveWorkCategoryCode(fabricatorData),
  };
}

async function loadProjectCityNormalized(
  projectData: Record<string, unknown>,
  homeownerCityCache: Map<string, string>,
): Promise<string> {
  const directCity = cityFromData(projectData);
  if (directCity) {
    return directCity;
  }

  const homeownerId = trimOrEmpty(projectData.homeownerId);
  if (!homeownerId) {
    return "";
  }

  const cached = homeownerCityCache.get(homeownerId);
  if (cached !== undefined) {
    return cached;
  }

  const homeownerSnap = await db.collection("users").doc(homeownerId).get();
  const homeownerData = (homeownerSnap.data() || {}) as Record<string, unknown>;
  const resolved = cityFromData(homeownerData);
  homeownerCityCache.set(homeownerId, resolved);
  return resolved;
}

async function vendorAlreadyResponded(
  projectId: string,
  vendorUid: string,
): Promise<boolean> {
  const direct = await db
    .collection("bid_projects")
    .doc(projectId)
    .collection("responses")
    .doc(vendorUid)
    .get();
  if (direct.exists) {
    return true;
  }

  const query = await db
    .collection("bid_projects")
    .doc(projectId)
    .collection("responses")
    .where("vendorId", "==", vendorUid)
    .limit(1)
    .get();
  return !query.empty;
}

export const listFabricatorOpenBidProjects = functions.https.onCall(
  async (_data, context) => {
    const uid = ensureAuthenticatedCaller(context);
    requireVerifiedApp(context);
    await assertFabricatorMarketplaceAccess(uid);
    const accessProfile = await loadAccessProfile(uid);

    if (!accessProfile.cityNormalized || !accessProfile.workCategoryCode) {
      throw new functions.https.HttpsError(
        "failed-precondition",
        "Complete your city and work category in your profile, then refresh listings.",
      );
    }

    const now = new Date();
    const homeownerCityCache = new Map<string, string>();
    const baseQuery = db
      .collection("bid_projects")
      .where("homeownerCityNormalized", "==", accessProfile.cityNormalized)
      .orderBy("createdAt", "desc")
      .limit(queryLimit);

    const listings: Array<Record<string, unknown>> = [];
    let cursor: admin.firestore.QueryDocumentSnapshot | undefined;
    let rawCount = 0;
    while (listings.length < openBidLimit) {
      const querySnapshot = await (cursor ? baseQuery.startAfter(cursor) : baseQuery).get();
      rawCount += querySnapshot.size;
      if (querySnapshot.empty) break;
      for (const doc of querySnapshot.docs) {
        const data = (doc.data() || {}) as Record<string, unknown>;

        if (trimOrEmpty(data.source) === "fabricator_app") {
          continue;
        }

        if (trimOrEmpty(data.homeownerId) === uid) {
          continue;
        }

        if (!isOpenBidProject(data, now)) {
          continue;
        }

        const projectWorkCategoryCode = resolveWorkCategoryCode(data);
        if (
          !projectWorkCategoryCode ||
          projectWorkCategoryCode !== accessProfile.workCategoryCode
        ) {
          continue;
        }

        const projectCityNormalized = await loadProjectCityNormalized(
          data,
          homeownerCityCache,
        );
        if (
          !projectCityNormalized ||
          projectCityNormalized !== accessProfile.cityNormalized
        ) {
          continue;
        }

        if (await vendorAlreadyResponded(doc.id, uid)) {
          continue;
        }

        listings.push({
          projectId: doc.id,
          source: trimOrEmpty(data.source),
          homeownerId: trimOrEmpty(data.homeownerId),
          homeownerName: trimOrEmpty(data.homeownerName) || "Customer",
          projectTitle: trimOrEmpty(data.projectTitle),
          scope: trimOrEmpty(data.scope),
          estimatePayload: asPlainMap(data.estimatePayload),
          estimatedAmountByApp: bidBudgetPkr(data),
          createdAtMillis: toMillis(data.createdAt),
          expiresAtMillis: toMillis(data.expiresAt),
        });

        if (listings.length >= openBidLimit) {
          break;
        }
      }

      if (querySnapshot.size < queryLimit) break;
      cursor = querySnapshot.docs[querySnapshot.docs.length - 1];
    }

    functions.logger.info("listFabricatorOpenBidProjects", {
      uid,
      cityNormalized: accessProfile.cityNormalized,
      workCategoryCode: accessProfile.workCategoryCode,
      rawCount,
      resultCount: listings.length,
    });

    return {
      cityNormalized: accessProfile.cityNormalized,
      listings,
    };
  },
);
