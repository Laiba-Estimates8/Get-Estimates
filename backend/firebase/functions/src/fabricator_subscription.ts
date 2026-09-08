import * as admin from "firebase-admin";
import {logger} from "firebase-functions";
import {onCall, HttpsError} from "firebase-functions/v2/https";
import {onDocumentWritten} from "firebase-functions/v2/firestore";

const db = admin.firestore();

type SubscriptionStatus =
  | "trialing"
  | "active"
  | "grace_period"
  | "canceled"
  | "revoked"
  | "expired"
  | "paused";

const DEFAULT_YEARLY_DISCOUNT_PERCENT = 15;

function addMonths(date: Date, months: number): Date {
  return new Date(
    date.getFullYear(),
    date.getMonth() + months,
    date.getDate(),
    date.getHours(),
    date.getMinutes(),
    date.getSeconds(),
    date.getMilliseconds(),
  );
}

function addDays(date: Date, days: number): Date {
  return new Date(date.getTime() + (days * 24 * 60 * 60 * 1000));
}

function toDate(value: unknown): Date | null {
  if (value instanceof admin.firestore.Timestamp) {
    return value.toDate();
  }
  if (value instanceof Date) {
    return value;
  }
  return null;
}

function asString(value: unknown): string {
  return String(value ?? "").trim();
}

function asBool(value: unknown, fallback = false): boolean {
  if (typeof value === "boolean") return value;
  if (typeof value === "string") {
    const normalized = value.trim().toLowerCase();
    if (normalized === "true") return true;
    if (normalized === "false") return false;
  }
  return fallback;
}

function asNumber(value: unknown, fallback = 0): number {
  if (typeof value === "number" && Number.isFinite(value)) return value;
  if (typeof value === "string") {
    const parsed = Number(value.trim());
    if (Number.isFinite(parsed)) return parsed;
  }
  return fallback;
}

function normalizedPlanInterval(value: unknown): "monthly" | "yearly" {
  return asString(value).toLowerCase() === "yearly" ? "yearly" : "monthly";
}

function planBaseId(planId: string): string {
  return planId
    .replaceAll("_monthly", "")
    .replaceAll("_yearly", "")
    .trim();
}

function yearlyPriceFromMonthly(monthlyPricePkr: number, discountPercent: number): number {
  const normalizedMonthly = Math.max(0, Math.trunc(monthlyPricePkr));
  const normalizedDiscount = Math.min(100, Math.max(0, discountPercent));
  return Math.max(
    0,
    Math.round((normalizedMonthly * 12) * ((100 - normalizedDiscount) / 100)),
  );
}

function statusLabel(status: string): string {
  switch (status) {
    case "trialing":
      return "Trial";
    case "active":
      return "Active";
    case "grace_period":
      return "Grace Period";
    case "canceled":
      return "Canceled";
    case "revoked":
      return "Revoked";
    case "expired":
      return "Expired";
    default:
      return "Subscription";
  }
}

function planLabel(plan: Record<string, unknown> | undefined, fallbackId: string): string {
  const direct = asString(plan?.label);
  const interval = normalizedPlanInterval(plan?.interval ?? fallbackId);
  const raw = direct || planBaseId(fallbackId).replaceAll("_", " ").trim();
  if (!raw) return "";
  const baseLabel = raw
    .split(" ")
    .map((part) => part ? `${part[0]!.toUpperCase()}${part.slice(1)}` : "")
    .join(" ");
  return `${baseLabel} ${interval === "yearly" ? "Yearly" : "Monthly"}`.trim();
}

function buildDefaultPlanEntries(
  existingPlans?: Record<string, Record<string, unknown>>,
) {
  const tiers = [
    {
      baseId: "silver",
      label: "Silver",
      monthlyPricePkr: 2000,
      estimateLimit: 25,
      biddingAccess: "none",
    },
    {
      baseId: "gold",
      label: "Gold",
      monthlyPricePkr: 4000,
      estimateLimit: 75,
      biddingAccess: "limited",
    },
    {
      baseId: "platinum",
      label: "Platinum",
      monthlyPricePkr: 5000,
      estimateLimit: null,
      biddingAccess: "unlimited",
    },
  ] as const;

  const plans: Record<string, Record<string, unknown>> = {};
  for (const tier of tiers) {
    const monthlyPlanId = `${tier.baseId}_monthly`;
    const yearlyPlanId = `${tier.baseId}_yearly`;
    const existingMonthly = existingPlans?.[monthlyPlanId];
    const existingYearly = existingPlans?.[yearlyPlanId];
    const label = asString(existingMonthly?.label) || tier.label;
    const monthlyPricePkr = Math.max(
      0,
      Math.trunc(asNumber(existingMonthly?.pricePkr, tier.monthlyPricePkr)),
    );
    const yearlyDiscountPercent = Math.min(
      100,
      Math.max(
        0,
        asNumber(
          existingYearly?.yearlyDiscountPercent,
          DEFAULT_YEARLY_DISCOUNT_PERCENT,
        ),
      ),
    );
    const features =
      (existingMonthly?.features as Record<string, unknown> | undefined) ?? {
        estimateLimit: tier.estimateLimit,
        biddingAccess: tier.biddingAccess,
        homeownerMessageInitiationEnabled: true,
        fabricatorReplyEnabled: true,
      };
    plans[monthlyPlanId] = {
      label,
      interval: "monthly",
      pricePkr: monthlyPricePkr,
      storeProductId: `getestimates_fabricator_${monthlyPlanId}`,
      features,
    };
    plans[yearlyPlanId] = {
      label: asString(existingYearly?.label) || label,
      interval: "yearly",
      pricePkr: yearlyPriceFromMonthly(monthlyPricePkr, yearlyDiscountPercent),
      monthlyPricePkr,
      yearlyDiscountPercent,
      linkedMonthlyPlanId: monthlyPlanId,
      storeProductId: `getestimates_fabricator_${yearlyPlanId}`,
      features:
        (existingYearly?.features as Record<string, unknown> | undefined) ??
        features,
    };
  }
  return plans;
}

function buildDefaultCatalogDoc() {
  return {
    fabricator: {
      enabled: true,
      trialMonths: 3,
      graceDays: 3,
      plans: buildDefaultPlanEntries(),
    },
    homeowner: {
      enabled: false,
      deferred: true,
      requiresAdminEnablement: true,
    },
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  };
}

function buildDefaultPaymentConfigDoc() {
  return {
    enabled: true,
    title: "Manual Bank Transfer",
    instructions:
      "Pay the selected amount to the official account below, upload a clear screenshot, and wait for office review.",
    bankName: "",
    accountTitle: "",
    accountNumber: "",
    iban: "",
    branchName: "",
    walletLabel: "",
    walletNumber: "",
    supportNote:
      "Payer name must match the account name or payment may be rejected.",
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  };
}

async function ensureSubscriptionConfigDocs() {
  const catalogRef = db.collection("app_config").doc("subscription_catalog");
  const paymentConfigRef = db
    .collection("app_config")
    .doc("fabricator_subscription_payment_config");
  const [catalogSnap, paymentSnap] = await Promise.all([
    catalogRef.get(),
    paymentConfigRef.get(),
  ]);
  const writes: Promise<unknown>[] = [];
  if (!catalogSnap.exists) {
    writes.push(catalogRef.set(buildDefaultCatalogDoc(), {merge: true}));
  } else {
    const catalogData = (catalogSnap.data() ?? {}) as Record<string, unknown>;
    const fabricatorCatalog = (catalogData.fabricator ?? {}) as Record<
      string,
      unknown
    >;
    const existingPlans = (fabricatorCatalog.plans ?? {}) as Record<
      string,
      Record<string, unknown>
    >;
    const defaultPlans = buildDefaultPlanEntries(existingPlans);
    const planUpdates: Record<string, unknown> = {};
    for (const [planId, planData] of Object.entries(defaultPlans)) {
      const existingPlan = existingPlans[planId];
      if (!existingPlan) {
        planUpdates[planId] = planData;
        continue;
      }
      const missingFields: Record<string, unknown> = {};
      for (const [field, value] of Object.entries(planData)) {
        if (existingPlan[field] === undefined) {
          missingFields[field] = value;
        }
      }
      if (Object.keys(missingFields).length > 0) {
        planUpdates[planId] = {
          ...existingPlan,
          ...missingFields,
        };
      }
    }
    const catalogPatch: Record<string, unknown> = {};
    if (Object.keys(planUpdates).length > 0) {
      catalogPatch["fabricator"] = {
        plans: planUpdates,
      };
    }
    const existingFabricatorPatch =
      (catalogPatch["fabricator"] as Record<string, unknown> | undefined) ?? {};
    if (fabricatorCatalog.enabled === undefined) {
      catalogPatch["fabricator"] = {
        ...existingFabricatorPatch,
        enabled: true,
      };
    }
    const enabledPatch =
      (catalogPatch["fabricator"] as Record<string, unknown> | undefined) ?? {};
    if (fabricatorCatalog.trialMonths === undefined) {
      catalogPatch["fabricator"] = {
        ...enabledPatch,
        trialMonths: 3,
      };
    }
    const trialPatch =
      (catalogPatch["fabricator"] as Record<string, unknown> | undefined) ?? {};
    if (fabricatorCatalog.graceDays === undefined) {
      catalogPatch["fabricator"] = {
        ...trialPatch,
        graceDays: 3,
      };
    }
    if (Object.keys(catalogPatch).length > 0) {
      writes.push(
        catalogRef.set({
          ...catalogPatch,
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        }, {merge: true}),
      );
    }
  }
  if (!paymentSnap.exists) {
    writes.push(paymentConfigRef.set(buildDefaultPaymentConfigDoc(), {merge: true}));
  }
  if (writes.length > 0) {
    await Promise.all(writes);
  }
}

function computeEntitlement(data: Record<string, unknown>, now: Date) {
  const status = asString(data.status) as SubscriptionStatus;
  const trialEndsAt = toDate(data.trialEndsAt);
  const currentPeriodEndAt = toDate(data.currentPeriodEndAt);
  const graceEndsAt = toDate(data.graceEndsAt);

  const isTrial = status === "trialing" && trialEndsAt !== null && trialEndsAt > now;
  const isActive = status === "active" && currentPeriodEndAt !== null && currentPeriodEndAt > now;
  const isCanceledActive =
    status === "canceled" && currentPeriodEndAt !== null && currentPeriodEndAt > now;
  const isGrace =
    status === "grace_period" && graceEndsAt !== null && graceEndsAt > now;
  const entitlementActive = isTrial || isActive || isCanceledActive || isGrace;

  let entitlementSource = "none";
  if (isTrial) {
    entitlementSource = "trial";
  } else if (isActive || isCanceledActive) {
    entitlementSource = "paid";
  } else if (isGrace) {
    entitlementSource = "grace";
  }

  return {entitlementActive, entitlementSource};
}

function buildPublicMirror(
  data: Record<string, unknown>,
  catalogData: Record<string, unknown> | undefined,
) {
  const now = new Date();
  const status = asString(data.status);
  const planId = asString(data.planId);
  const fabricatorCatalog = (catalogData?.fabricator ?? {}) as Record<string, unknown>;
  const plans = (fabricatorCatalog.plans ?? {}) as Record<string, Record<string, unknown>>;
  const selectedPlan = plans[planId];
  const featureFlags = (data.featureFlags ?? {}) as Record<string, unknown>;
  const computed = computeEntitlement(data, now);
  const publicReplyEnabled =
    computed.entitlementActive &&
    asBool(featureFlags.fabricatorReplyEnabled, true);
  const homeownerMessageInitiationEnabled = asBool(
    featureFlags.homeownerMessageInitiationEnabled,
    true,
  );

  const publicFields: Record<string, unknown> = {
    homeownerMessageInitiationEnabled,
    fabricatorReplyEnabled: publicReplyEnabled,
    subscriptionPublicStatus: status,
    subscriptionPlanId: planId,
    subscriptionPlanLabel: planLabel(selectedPlan, planId),
    subscriptionPlanInterval: asString(data.planInterval),
    subscriptionContactAdminRequired: status === "needs_admin_review",
    subscriptionEntitlementActive: computed.entitlementActive,
    subscriptionEntitlementSource: computed.entitlementSource,
    subscriptionStatusLabel: statusLabel(status),
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  };

  const trialEndsAt = toDate(data.trialEndsAt);
  const currentPeriodEndAt = toDate(data.currentPeriodEndAt);
  const graceEndsAt = toDate(data.graceEndsAt);
  if (trialEndsAt) {
    publicFields.subscriptionTrialEndsAt = admin.firestore.Timestamp.fromDate(
      trialEndsAt,
    );
  }
  if (currentPeriodEndAt) {
    publicFields.subscriptionCurrentPeriodEndAt =
      admin.firestore.Timestamp.fromDate(currentPeriodEndAt);
  }
  if (graceEndsAt) {
    publicFields.subscriptionGraceEndsAt = admin.firestore.Timestamp.fromDate(
      graceEndsAt,
    );
  }
  return publicFields;
}

function isFabricatorUser(userData: Record<string, unknown>): boolean {
  const role = asString(userData.role).toLowerCase();
  const roles = Array.isArray(userData.roles)
    ? userData.roles.map((value) => asString(value).toLowerCase())
    : [];
  return role === "fabricator" || roles.includes("fabricator");
}

function isSubscriptionManagerUser(userData: Record<string, unknown>): boolean {
  const role = asString(userData.role).toLowerCase();
  const roles = Array.isArray(userData.roles)
    ? userData.roles.map((value) => asString(value).toLowerCase())
    : [];
  return role === "cto" ||
    role === "superadmin" ||
    role === "super_admin" ||
    roles.includes("cto") ||
    roles.includes("superadmin") ||
    roles.includes("super_admin");
}

function isPaymentReviewerUser(userData: Record<string, unknown>): boolean {
  const role = asString(userData.role).toLowerCase();
  const roles = Array.isArray(userData.roles)
    ? userData.roles.map((value) => asString(value).toLowerCase())
    : [];
  const allowed = new Set([
    "superadmin",
    "super_admin",
    "cto",
    "operationsmanager",
    "admin",
    "financeaccounts",
  ]);
  return allowed.has(role) || roles.some((value) => allowed.has(value));
}

function safeOperationId(value: unknown): string {
  const normalized = asString(value).replace(/[^a-zA-Z0-9_-]/g, "");
  if (normalized.length < 12 || normalized.length > 96) {
    throw new HttpsError("invalid-argument", "A valid client operation id is required.");
  }
  return normalized;
}

export const submitFabricatorSubscriptionPaymentRequest = onCall(
  {enforceAppCheck: true},
  async (request) => {
  const uid = request.auth?.uid;
  if (!uid) {
    throw new HttpsError("unauthenticated", "Sign in again to continue.");
  }

  const planId = asString(request.data?.planId);
  const payerName = asString(request.data?.payerName);
  const proofStoragePath = asString(request.data?.proofStoragePath);
  const clientOperationId = safeOperationId(request.data?.clientOperationId);
  if (!planId || !payerName || !proofStoragePath) {
    throw new HttpsError("invalid-argument", "Plan, payer name, and payment proof are required.");
  }
  const expectedPrefix = `fabricators/subscriptions/payment_proofs/${uid}/${clientOperationId}/`;
  if (!proofStoragePath.startsWith(expectedPrefix)) {
    throw new HttpsError("permission-denied", "Payment proof path does not belong to this account.");
  }

  await ensureSubscriptionConfigDocs();
  const [userSnap, catalogSnap, subscriptionSnap] = await Promise.all([
    db.collection("users").doc(uid).get(),
    db.collection("app_config").doc("subscription_catalog").get(),
    db.collection("fabricator_subscriptions").doc(uid).get(),
  ]);
  const userData = (userSnap.data() ?? {}) as Record<string, unknown>;
  if (!isFabricatorUser(userData) || asString(userData.verificationStatus).toLowerCase() !== "approved") {
    throw new HttpsError("failed-precondition", "An approved fabricator account is required.");
  }

  const catalog = (catalogSnap.data() ?? {}) as Record<string, unknown>;
  const fabricatorCatalog = (catalog.fabricator ?? {}) as Record<string, unknown>;
  const plans = (fabricatorCatalog.plans ?? {}) as Record<string, Record<string, unknown>>;
  const plan = plans[planId];
  if (!plan) {
    throw new HttpsError("not-found", "The selected subscription plan is unavailable.");
  }

  const file = admin.storage().bucket().file(proofStoragePath);
  const [exists] = await file.exists();
  if (!exists) {
    throw new HttpsError("not-found", "Payment proof upload was not found.");
  }
  const [metadata] = await file.getMetadata();
  const size = Number(metadata.size ?? 0);
  const contentType = asString(metadata.contentType).toLowerCase();
  if (!Number.isFinite(size) || size <= 0 || size > 10 * 1024 * 1024 || !contentType.startsWith("image/")) {
    throw new HttpsError("invalid-argument", "Payment proof must be an image no larger than 10 MB.");
  }
  if (asString(metadata.metadata?.ownerUid) !== uid) {
    throw new HttpsError("permission-denied", "Payment proof ownership metadata is invalid.");
  }
  if (asString(metadata.metadata?.clientOperationId) !== clientOperationId) {
    throw new HttpsError("permission-denied", "Payment proof operation metadata is invalid.");
  }

  const interval = normalizedPlanInterval(plan.interval ?? planId);
  const billingCycleMonths = interval === "yearly" ? 12 : 1;
  const amountPkr = Math.max(0, Math.trunc(asNumber(plan.pricePkr)));
  const requestId = `${uid}_${clientOperationId}`;
  const requestRef = db.collection("fabricator_subscription_payment_requests").doc(requestId);
  const subscription = (subscriptionSnap.data() ?? {}) as Record<string, unknown>;
  const now = admin.firestore.FieldValue.serverTimestamp();
  return db.runTransaction(async (transaction) => {
    const existing = await transaction.get(requestRef);
    if (existing.exists) {
      const data = existing.data() ?? {};
      if (asString(data.ownerUid) !== uid || asString(data.clientOperationId) !== clientOperationId) {
        throw new HttpsError("already-exists", "Payment request id is already in use.");
      }
      return {
        requestId,
        status: asString(data.status),
        revision: asNumber(data.revision, 1),
        idempotentReplay: true,
      };
    }
    transaction.create(requestRef, {
      requestId,
      fabricatorId: uid,
      ownerUid: uid,
      clientOperationId,
      planId,
      planLabel: planLabel(plan, planId),
      planInterval: interval,
      billingCycleMonths,
      amountPkr,
      planSnapshot: {
        planId,
        label: planLabel(plan, planId),
        interval,
        billingCycleMonths,
        amountPkr,
        catalogUpdatedAt: catalog.updatedAt ?? null,
      },
      status: "submitted",
      revision: 1,
      paymentMethod: "manual_transfer",
      paymentProofImagePath: proofStoragePath,
      paymentScreenshotFileName: proofStoragePath.split("/").pop() ?? "payment_proof",
      payerName,
      linkedSubscriptionId: uid,
      previousSubscriptionStatus: asString(subscription.status),
      submittedAt: now,
      createdAt: now,
      updatedAt: now,
    });
    return {requestId, status: "submitted", revision: 1};
  });
  },
);

export const reviewFabricatorSubscriptionPaymentRequest = onCall(async (request) => {
  const reviewerUid = request.auth?.uid;
  if (!reviewerUid) {
    throw new HttpsError("unauthenticated", "Sign in again to continue.");
  }
  const requestId = asString(request.data?.requestId);
  const decision = asString(request.data?.decision).toLowerCase();
  const reviewNote = asString(request.data?.reviewNote);
  const expectedRevision = Math.trunc(asNumber(request.data?.expectedRevision));
  if (!requestId || !["approved", "rejected"].includes(decision) || expectedRevision < 1) {
    throw new HttpsError("invalid-argument", "Request, decision, and revision are required.");
  }
  const reviewerSnap = await db.collection("users").doc(reviewerUid).get();
  const reviewerData = (reviewerSnap.data() ?? {}) as Record<string, unknown>;
  if (!isPaymentReviewerUser(reviewerData)) {
    throw new HttpsError("permission-denied", "This account cannot review subscription payments.");
  }

  const requestRef = db.collection("fabricator_subscription_payment_requests").doc(requestId);
  const eventRef = db.collection("fabricator_subscription_events").doc();
  if (decision === "approved") {
    const payment = (await requestRef.get()).data();
    if (!payment) throw new HttpsError("not-found", "Payment request was not found.");
    const path = asString(payment.paymentProofImagePath);
    const owner = asString(payment.ownerUid ?? payment.fabricatorId);
    const operation = asString(payment.clientOperationId);
    if (!operation || !path.startsWith(`fabricators/subscriptions/payment_proofs/${owner}/${operation}/`)) {
      throw new HttpsError("failed-precondition", "Payment proof requires manual validation.");
    }
    try {
      const [metadata] = await admin.storage().bucket().file(path).getMetadata();
      if (asString(metadata.metadata?.ownerUid) !== owner ||
          asString(metadata.metadata?.clientOperationId) !== operation ||
          !asString(metadata.contentType).startsWith("image/") ||
          !Number.isFinite(Number(metadata.size)) ||
          Number(metadata.size) <= 0 || Number(metadata.size) > 10 * 1024 * 1024) {
        throw new Error("Invalid evidence");
      }
    } catch (_) {
      throw new HttpsError("failed-precondition", "Payment proof is missing or invalid. Do not approve this request.");
    }
  }
  const result = await db.runTransaction(async (transaction) => {
    const requestSnap = await transaction.get(requestRef);
    if (!requestSnap.exists) throw new HttpsError("not-found", "Payment request was not found.");
    const payment = (requestSnap.data() ?? {}) as Record<string, unknown>;
    const revision = Math.trunc(asNumber(payment.revision, 1));
    if (revision !== expectedRevision) {
      throw new HttpsError("aborted", "Payment request changed. Refresh and review again.");
    }
    if (asString(payment.status) !== "submitted") {
      throw new HttpsError("failed-precondition", "Only submitted requests can be reviewed.");
    }
    const fabricatorId = asString(payment.fabricatorId);
    const subscriptionRef = db.collection("fabricator_subscriptions").doc(fabricatorId);
    const subscriptionSnap = await transaction.get(subscriptionRef);
    const subscription = (subscriptionSnap.data() ?? {}) as Record<string, unknown>;
    const reviewedAt = admin.firestore.Timestamp.now();

    if (decision === "approved") {
      const currentEnd = toDate(subscription.currentPeriodEndAt);
      const base = currentEnd && currentEnd > reviewedAt.toDate() ? currentEnd : reviewedAt.toDate();
      const months = Math.max(1, Math.trunc(asNumber(payment.billingCycleMonths, 1)));
      const nextEnd = addMonths(base, months);
      transaction.set(subscriptionRef, {
        fabricatorId,
        ownerUid: fabricatorId,
        status: "active",
        planId: asString(payment.planId),
        planLabel: asString(payment.planLabel),
        planInterval: normalizedPlanInterval(payment.planInterval),
        billingCycleMonths: months,
        currentPeriodStartAt: reviewedAt,
        currentPeriodEndAt: admin.firestore.Timestamp.fromDate(nextEnd),
        subscriptionStartedAt: subscription.subscriptionStartedAt ?? reviewedAt,
        cancelAtPeriodEnd: false,
        cancelRequestedAt: null,
        graceStartedAt: null,
        graceEndsAt: null,
        lastPaidAt: reviewedAt,
        nextBillingDueAt: admin.firestore.Timestamp.fromDate(nextEnd),
        entitlementActive: true,
        entitlementSource: "paid",
        paymentStatus: "approved",
        managedByUid: reviewerUid,
        managedByRole: asString(reviewerData.role) || "office",
        managementNote: reviewNote || "Payment approved from Office Suite.",
        updatedAt: reviewedAt,
      }, {merge: true});
    }

    transaction.update(requestRef, {
      status: decision,
      revision: revision + 1,
      reviewDecision: decision,
      reviewNote,
      reviewedAt,
      reviewedByUid: reviewerUid,
      reviewedByRole: asString(reviewerData.role) || "office",
      updatedAt: reviewedAt,
    });
    transaction.set(eventRef, {
      eventType: decision === "approved" ? "approve_and_activate_paid_plan" : "payment_rejected",
      fabricatorId,
      requestId,
      performedByUid: reviewerUid,
      performedByRole: asString(reviewerData.role) || "office",
      decision,
      createdAt: reviewedAt,
    });
    return {fabricatorId, status: decision, revision: revision + 1};
  });
  return {requestId, ...result};
});

async function initializeFabricatorSubscriptionRecord(
  uid: string,
  userData: Record<string, unknown>,
  catalogData: Record<string, unknown>,
  options?: {
    performedByUid?: string | null;
    performedByRole?: string | null;
    sourceLabel?: string;
  },
) {
  const subscriptionRef = db.collection("fabricator_subscriptions").doc(uid);
  const subscriptionSnap = await subscriptionRef.get();
  if (subscriptionSnap.exists) {
    return {
      subscriptionId: uid,
      existed: true,
      contactAdminRequired: false,
      created: false,
    };
  }

  // Auth creation time cannot be edited by mobile clients.
  const authRecord = await admin.auth().getUser(uid);
  const authCreatedAt = new Date(authRecord.metadata.creationTime);
  const createdAt = Number.isFinite(authCreatedAt.getTime()) ? authCreatedAt : null;
  const fabricatorCatalog = (catalogData.fabricator ?? {}) as Record<string, unknown>;
  const trialMonthsRaw = fabricatorCatalog.trialMonths;
  const trialMonths = typeof trialMonthsRaw === "number" && trialMonthsRaw > 0
    ? trialMonthsRaw
    : 3;
  const defaultPlanId = "silver_monthly";
  const performedByUid = options?.performedByUid ?? uid;
  const performedByRole = options?.performedByRole ?? "system";
  const sourceLabel = options?.sourceLabel ?? "Subscription record created from Firebase Auth creation time.";

  if (!createdAt) {
    await subscriptionRef.set({
      fabricatorId: uid,
      ownerUid: uid,
      status: "needs_admin_review",
      planId: defaultPlanId,
      planInterval: "monthly",
      billingCycleMonths: 1,
      entitlementActive: false,
      entitlementSource: "none",
      featureFlags: {
        homeownerMessageInitiationEnabled: true,
        fabricatorReplyEnabled: false,
      },
      billingProvider: "manual_office_review",
      paymentStatus: "not_required",
      trialAnchorSource: "firebase_auth.creationTime",
      trialAnchorAt: null,
      managedByUid: null,
      managedByRole: null,
      managementNote: "Missing or invalid Auth creation time. Contact admin.",
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    }, {merge: true});
    logger.warn("initializeFabricatorSubscriptionRecord missing createdAt", {uid});
    return {
      subscriptionId: uid,
      existed: false,
      contactAdminRequired: true,
      created: true,
    };
  }

  const trialEndsAt = addMonths(createdAt, trialMonths);
  await subscriptionRef.set({
    fabricatorId: uid,
    ownerUid: uid,
    status: "trialing",
    planId: defaultPlanId,
    planInterval: "monthly",
    billingCycleMonths: 1,
    trialStartedAt: admin.firestore.Timestamp.fromDate(createdAt),
    trialEndsAt: admin.firestore.Timestamp.fromDate(trialEndsAt),
    subscriptionStartedAt: null,
    currentPeriodStartAt: null,
    currentPeriodEndAt: null,
    cancelAtPeriodEnd: false,
    cancelRequestedAt: null,
    canceledAt: null,
    graceStartedAt: null,
    graceEndsAt: null,
    revokedAt: null,
    revocationReason: null,
    lastPaidAt: null,
    nextBillingDueAt: null,
    entitlementActive: true,
    entitlementSource: "trial",
    featureFlags: {
      homeownerMessageInitiationEnabled: true,
      fabricatorReplyEnabled: true,
    },
    billingProvider: "manual_office_review",
    billingReferenceId: null,
    paymentStatus: "not_required",
    trialAnchorSource: "firebase_auth.creationTime",
    trialAnchorAt: admin.firestore.Timestamp.fromDate(createdAt),
    managedByUid: null,
    managedByRole: null,
    managementNote: null,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  }, {merge: true});

  await subscriptionRef.collection("events").add({
    eventType: "trial_initialized",
    fabricatorId: uid,
    beforeStatus: null,
    afterStatus: "trialing",
    performedByUid,
    performedByRole,
    note: sourceLabel,
    metadata: {
      trialMonths,
      trialStartedAt: createdAt.toISOString(),
      trialEndsAt: trialEndsAt.toISOString(),
    },
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
  });

  return {
    subscriptionId: uid,
    existed: false,
    created: true,
    contactAdminRequired: false,
    trialEndsAt: trialEndsAt.toISOString(),
  };
}

export const ensureFabricatorSubscriptionRecord = onCall(
  {enforceAppCheck: true},
  async (request) => {
  const uid = request.auth?.uid;
  if (!uid) {
    throw new HttpsError("unauthenticated", "Sign in again to continue.");
  }

  await ensureSubscriptionConfigDocs();

  const userRef = db.collection("users").doc(uid);
  const subscriptionRef = db.collection("fabricator_subscriptions").doc(uid);
  const catalogRef = db.collection("app_config").doc("subscription_catalog");

  const [userSnap, subscriptionSnap, catalogSnap] = await Promise.all([
    userRef.get(),
    subscriptionRef.get(),
    catalogRef.get(),
  ]);

  const userData = userSnap.data() ?? {};
  const isFabricator = isFabricatorUser(userData);
  if (!isFabricator) {
    throw new HttpsError(
      "failed-precondition",
      "Only fabricator accounts can use this subscription flow.",
    );
  }

  if (subscriptionSnap.exists) {
    return {
      subscriptionId: uid,
      existed: true,
    };
  }

  const catalogData = catalogSnap.data() ?? buildDefaultCatalogDoc();
  return initializeFabricatorSubscriptionRecord(
    uid,
    userData,
    catalogData,
    {
      performedByUid: uid,
      performedByRole: "fabricator",
      sourceLabel: "Subscription record created from Firebase Auth creation time.",
    },
  );
  },
);

export const backfillFabricatorSubscriptionRecords = onCall(async (request) => {
  const callerUid = request.auth?.uid;
  if (!callerUid) {
    throw new HttpsError("unauthenticated", "Sign in again to continue.");
  }

  const callerSnap = await db.collection("users").doc(callerUid).get();
  const callerData = (callerSnap.data() ?? {}) as Record<string, unknown>;
  if (!isSubscriptionManagerUser(callerData)) {
    throw new HttpsError(
      "permission-denied",
      "Only CTO or Superadmin can backfill subscription records.",
    );
  }

  await ensureSubscriptionConfigDocs();
  const catalogSnap = await db.collection("app_config").doc("subscription_catalog").get();
  const catalogData = (catalogSnap.data() ?? buildDefaultCatalogDoc()) as Record<string, unknown>;
  const rawBatchSize = Number(request.data?.batchSize ?? 50);
  const batchSize = Number.isFinite(rawBatchSize) ?
    Math.max(1, Math.min(200, Math.trunc(rawBatchSize))) :
    50;
  const dryRun = request.data?.dryRun === true;

  const [primaryRoleSnap, multiRoleSnap] = await Promise.all([
    db.collection("users")
      .where("role", "==", "fabricator")
      .limit(batchSize)
      .get(),
    db.collection("users")
      .where("roles", "array-contains", "fabricator")
      .limit(batchSize)
      .get(),
  ]);

  const orderedUsers = new Map<string, Record<string, unknown>>();
  for (const doc of [...primaryRoleSnap.docs, ...multiRoleSnap.docs]) {
    if (!orderedUsers.has(doc.id)) {
      orderedUsers.set(doc.id, (doc.data() ?? {}) as Record<string, unknown>);
    }
  }

  let scannedCount = 0;
  let createdCount = 0;
  let existingCount = 0;
  let contactAdminCount = 0;
  const seededIds: string[] = [];
  const contactAdminIds: string[] = [];

  for (const [uid, userData] of orderedUsers.entries()) {
    scannedCount += 1;
    if (dryRun) {
      const subscriptionSnap = await db.collection("fabricator_subscriptions").doc(uid).get();
      if (subscriptionSnap.exists) {
        existingCount += 1;
      } else if (toDate(userData.createdAt) == null) {
        contactAdminCount += 1;
        contactAdminIds.push(uid);
      } else {
        createdCount += 1;
        seededIds.push(uid);
      }
      continue;
    }

    const result = await initializeFabricatorSubscriptionRecord(
      uid,
      userData,
      catalogData,
      {
        performedByUid: callerUid,
        performedByRole: "office",
        sourceLabel: "Subscription record backfilled from Firebase Auth creation time.",
      },
    );

    if (result.existed) {
      existingCount += 1;
      continue;
    }
    if (result.contactAdminRequired) {
      contactAdminCount += 1;
      contactAdminIds.push(uid);
      continue;
    }
    createdCount += 1;
    seededIds.push(uid);
  }

  logger.info("backfillFabricatorSubscriptionRecords completed", {
    callerUid,
    dryRun,
    batchSize,
    scannedCount,
    createdCount,
    existingCount,
    contactAdminCount,
  });

  return {
    dryRun,
    batchSize,
    scannedCount,
    createdCount,
    existingCount,
    contactAdminCount,
    seededIds,
    contactAdminIds,
  };
});

export const syncFabricatorSubscriptionSeedFromUser = onDocumentWritten(
  "users/{uid}",
  async (event) => {
    const uid = event.params.uid;
    const after = event.data?.after;
    if (!after?.exists) {
      return;
    }

    const userData = (after.data() ?? {}) as Record<string, unknown>;
    if (!isFabricatorUser(userData)) {
      return;
    }

    await ensureSubscriptionConfigDocs();
    const catalogSnap = await db.collection("app_config").doc("subscription_catalog").get();
    const catalogData = (catalogSnap.data() ?? buildDefaultCatalogDoc()) as Record<string, unknown>;

    const result = await initializeFabricatorSubscriptionRecord(
      uid,
      userData,
      catalogData,
      {
        performedByUid: "system",
        performedByRole: "system",
        sourceLabel: "Subscription record auto-created from Firebase Auth creation time.",
      },
    );

    if (result.created) {
      logger.info("syncFabricatorSubscriptionSeedFromUser initialized subscription", {
        uid,
        contactAdminRequired: result.contactAdminRequired ?? false,
      });
    }
  },
);

export const syncFabricatorSubscriptionPublicMirror = onDocumentWritten(
  "fabricator_subscriptions/{fabricatorId}",
  async (event) => {
    const fabricatorId = event.params.fabricatorId;
    const after = event.data?.after;
    if (!after?.exists) {
      return;
    }
    await ensureSubscriptionConfigDocs();
    const catalogSnap = await db.collection("app_config").doc("subscription_catalog").get();
    const data = after.data() ?? {};
    const publicFields = buildPublicMirror(
      data as Record<string, unknown>,
      catalogSnap.data() as Record<string, unknown> | undefined,
    );

    const computed = computeEntitlement(data as Record<string, unknown>, new Date());
    await Promise.all([
      db.collection("fabricators").doc(fabricatorId).set({
        uid: fabricatorId,
        source: "fabricator_app",
        ...publicFields,
      }, {merge: true}),
      db.collection("users").doc(fabricatorId).set({
        fabricatorSubscriptionStatus: asString(data.status),
        fabricatorEntitlementActive: computed.entitlementActive,
        fabricatorEntitlementSource: computed.entitlementSource,
        fabricatorSubscriptionPlanId: asString(data.planId),
        fabricatorSubscriptionPlanLabel: asString(publicFields.subscriptionPlanLabel),
        fabricatorSubscriptionPlanInterval: asString(data.planInterval),
        fabricatorTrialEndsAt: publicFields.subscriptionTrialEndsAt ?? null,
        fabricatorCurrentPeriodEndAt:
          publicFields.subscriptionCurrentPeriodEndAt ?? null,
        fabricatorGraceEndsAt: publicFields.subscriptionGraceEndsAt ?? null,
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      }, {merge: true}),
    ]);
  },
);

export function computeApprovalPeriodEnd(
  currentPeriodEndAt: Date | null,
  now: Date,
  cycleMonths = 1,
): Date {
  const base = currentPeriodEndAt && currentPeriodEndAt > now ? currentPeriodEndAt : now;
  return addMonths(base, cycleMonths);
}

export function computeGraceEnd(now: Date, graceDays: number): Date {
  return addDays(now, graceDays);
}
