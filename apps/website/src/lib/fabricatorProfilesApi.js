const DEFAULT_FIREBASE_PROJECT_ID = "get-estimates-pk";
const DEFAULT_FIREBASE_WEB_API_KEY = "AIzaSyBX7GXW_JgTvpFjNcbnLi0OTCQGdozXJgM";
const DEFAULT_PUBLIC_REVIEW_FUNCTION_URL =
  "https://us-central1-get-estimates-pk.cloudfunctions.net/submitFabricatorPublicReview";

export class FabricatorProfileApiError extends Error {
  constructor(message, { status = 0, code = "unknown" } = {}) {
    super(message);
    this.name = "FabricatorProfileApiError";
    this.status = status;
    this.code = code;
  }
}

function readEnv(name) {
  return import.meta.env?.[name]?.toString().trim() ?? "";
}

function getFirebaseConfig() {
  return {
    projectId: readEnv("VITE_FIREBASE_PROJECT_ID") || DEFAULT_FIREBASE_PROJECT_ID,
    apiKey: readEnv("VITE_FIREBASE_WEB_API_KEY") || DEFAULT_FIREBASE_WEB_API_KEY,
  };
}

function getPublicReviewEndpoint() {
  const configured = readEnv("VITE_PUBLIC_REVIEW_API_URL");
  if (configured) return configured;
  if (typeof window !== "undefined" && ["localhost", "127.0.0.1"].includes(window.location.hostname)) {
    return DEFAULT_PUBLIC_REVIEW_FUNCTION_URL;
  }
  return "/api/fabricator-public-review";
}

async function fetchWithTimeout(url, options, timeoutMs = 15000) {
  const controller = new AbortController();
  const timeout = setTimeout(() => controller.abort(), timeoutMs);
  try {
    return await fetch(url, {...options, signal: controller.signal});
  } catch (error) {
    if (error?.name === "AbortError") {
      throw new FabricatorProfileApiError(
        "The request took too long. Please check your connection and try again.",
        {code: "timeout"},
      );
    }
    throw new FabricatorProfileApiError(
      "We could not reach Get Estimates. Please check your connection and try again.",
      {code: "network"},
    );
  } finally {
    clearTimeout(timeout);
  }
}

function firestoreValueToJs(value) {
  if (!value || typeof value !== "object") return null;
  if ("stringValue" in value) return value.stringValue;
  if ("integerValue" in value) return Number(value.integerValue);
  if ("doubleValue" in value) return Number(value.doubleValue);
  if ("booleanValue" in value) return Boolean(value.booleanValue);
  if ("nullValue" in value) return null;
  if ("timestampValue" in value) return value.timestampValue;
  if ("arrayValue" in value) {
    return (value.arrayValue.values ?? []).map(firestoreValueToJs);
  }
  if ("mapValue" in value) {
    return Object.fromEntries(
      Object.entries(value.mapValue.fields ?? {}).map(([key, child]) => [
        key,
        firestoreValueToJs(child),
      ]),
    );
  }
  return null;
}

function documentToJs(doc) {
  const fields = Object.fromEntries(
    Object.entries(doc.fields ?? {}).map(([key, value]) => [
      key,
      firestoreValueToJs(value),
    ]),
  );
  return {
    id: doc.name?.split("/").pop() ?? "",
    ...fields,
  };
}

function mapReviewRow(doc, type) {
  return {
    id: doc.id,
    type,
    reviewerName:
      (type === "homeowner" ? doc.homeownerDisplayName : doc.displayName)?.toString().trim() ||
      "Anonymous",
    reviewText: doc.reviewText?.toString().trim() || "",
    rating: Number(type === "homeowner" ? doc.ratingOverall : doc.rating) || 0,
    city: doc.city?.toString().trim() || "",
    projectTitle: doc.projectTitle?.toString().trim() || "",
    verified:
      type === "homeowner" ||
      doc.verified === true ||
      Boolean(doc.verifiedRelationType?.toString().trim()),
    submittedAt: doc.submittedAt || "",
  };
}

function averageFor(items) {
  if (!items.length) return 0;
  return items.reduce((total, item) => total + (Number(item.rating) || 0), 0) / items.length;
}

function newestFirst(left, right) {
  return new Date(right.submittedAt || 0).getTime() - new Date(left.submittedAt || 0).getTime();
}

async function runStructuredQuery(
  from,
  where,
  orderBy = [],
  limit = 10,
  parentPath = "",
) {
  const { projectId, apiKey } = getFirebaseConfig();
  const encodedParentPath = parentPath
    ? `/${parentPath
        .split("/")
        .map((part) => encodeURIComponent(part))
        .join("/")}`
    : "";
  const response = await fetchWithTimeout(
    `https://firestore.googleapis.com/v1/projects/${projectId}/databases/(default)/documents${encodedParentPath}:runQuery?key=${apiKey}`,
    {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        structuredQuery: {
          from,
          where,
          orderBy,
          limit,
        },
      }),
    },
  );

  if (!response.ok) {
    const payload = await response.json().catch(() => ({}));
    const backendStatus = payload?.error?.status?.toString().toLowerCase() || "query_failed";
    throw new FabricatorProfileApiError(
      response.status === 403
        ? "This profile is not available publicly."
        : "We could not load this profile section right now.",
      {status: response.status, code: backendStatus},
    );
  }

  const rows = await response.json();
  return rows
    .map((row) => row.document)
    .filter(Boolean)
    .map(documentToJs);
}

export async function loadFabricatorPublicProfile(slug) {
  const normalizedSlug = slug?.toString().trim().toLowerCase();
  if (!normalizedSlug) {
    throw new Error("Fabricator profile slug is missing.");
  }

  const profileDocs = await runStructuredQuery(
    [{ collectionId: "fabricators" }],
    {
      compositeFilter: {
        op: "AND",
        filters: [
          {
            fieldFilter: {
              field: { fieldPath: "slug" },
              op: "EQUAL",
              value: { stringValue: normalizedSlug },
            },
          },
          {
            fieldFilter: {
              field: { fieldPath: "publicProfileEnabled" },
              op: "EQUAL",
              value: { booleanValue: true },
            },
          },
        ],
      },
    },
    [],
    1,
  );

  if (!profileDocs.length) {
    throw new FabricatorProfileApiError("This fabricator profile is not available.", {
      status: 404,
      code: "profile_not_found",
    });
  }

  const profile = profileDocs[0];
  const sectionResults = await Promise.allSettled([
    runStructuredQuery(
      [{ collectionId: "fabricator_public_reviews" }],
      {
        compositeFilter: {
          op: "AND",
          filters: [
            {
              fieldFilter: {
                field: { fieldPath: "fabricatorId" },
                op: "EQUAL",
                value: { stringValue: profile.id },
              },
            },
            {
              fieldFilter: {
                field: { fieldPath: "status" },
                op: "EQUAL",
                value: { stringValue: "published" },
              },
            },
          ],
        },
      },
      [],
      8,
    ),
    runStructuredQuery(
      [{ collectionId: "fabricator_homeowner_reviews" }],
      {
        compositeFilter: {
          op: "AND",
          filters: [
            {
              fieldFilter: {
                field: { fieldPath: "fabricatorId" },
                op: "EQUAL",
                value: { stringValue: profile.id },
              },
            },
            {
              fieldFilter: {
                field: { fieldPath: "status" },
                op: "EQUAL",
                value: { stringValue: "published" },
              },
            },
          ],
        },
      },
      [],
      8,
    ),
    runStructuredQuery(
      [{ collectionId: "past_projects" }],
      {
        fieldFilter: {
          field: { fieldPath: "isPublishedOnProfile" },
          op: "EQUAL",
          value: { booleanValue: true },
        },
      },
      [],
      6,
      `fabricators/${profile.id}`,
    ),
  ]);
  const [publicReviewsResult, homeownerReviewsResult, pastProjectsResult] = sectionResults;
  const publicReviewsRaw = publicReviewsResult.status === "fulfilled" ? publicReviewsResult.value : [];
  const homeownerReviewsRaw = homeownerReviewsResult.status === "fulfilled" ? homeownerReviewsResult.value : [];
  const pastProjectsRaw = pastProjectsResult.status === "fulfilled" ? pastProjectsResult.value : [];
  const unavailableSections = [
    publicReviewsResult.status === "rejected" ? "public reviews" : "",
    homeownerReviewsResult.status === "rejected" ? "homeowner reviews" : "",
    pastProjectsResult.status === "rejected" ? "past projects" : "",
  ].filter(Boolean);

  const publicReviews = publicReviewsRaw
    .map((row) => mapReviewRow(row, "public"))
    .sort(newestFirst);
  const homeownerReviews = homeownerReviewsRaw
    .map((row) => mapReviewRow(row, "homeowner"))
    .sort(newestFirst);
  const storedPublicStats = profile.publicReviewStats;
  const storedHomeownerStats = profile.homeownerReviewStats;
  const publicStats =
    publicReviews.length > 0 && Number(storedPublicStats?.averageRating) <= 0
      ? { averageRating: averageFor(publicReviews), reviewCount: publicReviews.length }
      : storedPublicStats ?? {
          averageRating: averageFor(publicReviews),
          reviewCount: publicReviews.length,
        };
  const homeownerStats =
    homeownerReviews.length > 0 && Number(storedHomeownerStats?.averageRating) <= 0
      ? { averageRating: averageFor(homeownerReviews), reviewCount: homeownerReviews.length }
      : storedHomeownerStats ?? {
          averageRating: averageFor(homeownerReviews),
          reviewCount: homeownerReviews.length,
        };

  return {
    id: profile.id,
    slug: profile.slug || normalizedSlug,
    shareUrl:
      profile.shareUrl || `https://getestimates.pk/profile/fabricator/${profile.slug || normalizedSlug}`,
    displayName: profile.fullName || profile.name || "Fabricator",
    categoryLabel: profile.workCategoryLabel || profile.categoryLabel || "Fabricator",
    city: profile.city || profile.businessLocation || "",
    about:
      profile.about ||
      "Professional fabricator available for residential and commercial projects.",
    profileImageUrl: profile.profileImageUrl || profile.photoUrl || "",
    publicReviewsEnabled: profile.publicReviewsEnabled !== false,
    publicReviewsDailyCap: Number(profile.publicReviewsDailyCap) || 0,
    publicReviewsDailyReceived: Number(profile.publicReviewsDailyReceived) || 0,
    publicReviews,
    homeownerReviews,
    publicStats: {
      averageRating: Number(publicStats.averageRating) || 0,
      reviewCount: Number(publicStats.reviewCount) || publicReviews.length,
    },
    homeownerStats: {
      averageRating: Number(homeownerStats.averageRating) || 0,
      reviewCount: Number(homeownerStats.reviewCount) || homeownerReviews.length,
    },
    unavailableSections,
    pastProjects: pastProjectsRaw
      .filter((item) => item.isPublishedOnProfile !== false)
      .sort((left, right) => (Number(left.displayOrder) || 0) - (Number(right.displayOrder) || 0))
      .map((item) => ({
        id: item.id,
        title: item.title?.toString().trim() || "Untitled project",
        summary:
          item.summary?.toString().trim() ||
          item.description?.toString().trim() ||
          "",
        imageUrl:
          item.coverImagePath?.toString().trim() ||
          (Array.isArray(item.imagePaths) ? item.imagePaths[0] : "") ||
          "",
      })),
  };
}

export async function submitFabricatorPublicReview({
  fabricatorId,
  fabricatorSlug,
  displayName,
  reviewText,
  city,
  rating,
}) {
  const response = await fetchWithTimeout(
    getPublicReviewEndpoint(),
    {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({
        fabricatorId: String(fabricatorId ?? "").trim(),
        fabricatorSlug: String(fabricatorSlug ?? "").trim(),
        displayName: String(displayName ?? "").trim(),
        reviewText: String(reviewText ?? "").trim(),
        city: String(city ?? "").trim(),
        rating: Number(rating) || 0,
        website: "",
      }),
    },
  );

  if (!response.ok) {
    const payload = await response.json().catch(() => ({}));
    throw new FabricatorProfileApiError(
      payload?.error || "We could not save your review right now. Please try again.",
      {status: response.status, code: "review_submission_failed"},
    );
  }

  return response.json();
}
