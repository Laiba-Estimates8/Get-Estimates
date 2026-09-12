import * as admin from "firebase-admin";
import {
  Environment,
  SignedDataVerifier,
} from "@apple/app-store-server-library";
import {GoogleAuth} from "google-auth-library";
import {HttpsError, onCall, onRequest} from "firebase-functions/v2/https";
import {onMessagePublished} from "firebase-functions/v2/pubsub";
import {createHash} from "node:crypto";
import {defineInt} from "firebase-functions/params";
import {onSchedule} from "firebase-functions/v2/scheduler";
import {logger} from "firebase-functions";

const db = admin.firestore();
const FABRICATOR_ANDROID_PACKAGE = "app.getestimates.fb";
const FABRICATOR_IOS_BUNDLE = "app.getestimates.fb";
const fabricatorAppleAppId = defineInt("FABRICATOR_APPLE_APP_ID", {default: 6798559217});

const STORE_PRODUCTS: Record<string, {planId: string; label: string; interval: string}> = {
  getestimates_fabricator_silver_monthly: {
    planId: "silver_monthly", label: "Silver Monthly", interval: "monthly",
  },
  getestimates_fabricator_silver_yearly: {
    planId: "silver_yearly", label: "Silver Yearly", interval: "yearly",
  },
  getestimates_fabricator_gold_monthly: {
    planId: "gold_monthly", label: "Gold Monthly", interval: "monthly",
  },
  getestimates_fabricator_gold_yearly: {
    planId: "gold_yearly", label: "Gold Yearly", interval: "yearly",
  },
  getestimates_fabricator_platinum_monthly: {
    planId: "platinum_monthly", label: "Platinum Monthly", interval: "monthly",
  },
  getestimates_fabricator_platinum_yearly: {
    planId: "platinum_yearly", label: "Platinum Yearly", interval: "yearly",
  },
};

export type VerifiedStorePurchase = {
  transactionId: string;
  originalTransactionId: string;
  linkedTransactionId?: string;
  accountToken: string;
  active: boolean;
  observedAt: number;
  cancelAtPeriodEnd: boolean;
  productId: string;
  expiresAt: Date;
  storeEnvironment?: string;
};

export function storeAccountToken(uid: string): string {
  const hex = createHash("sha256").update(`get-estimates-store-account-v1:${uid}`).digest("hex");
  return `${hex.slice(0, 8)}-${hex.slice(8, 12)}-4${hex.slice(13, 16)}-a${hex.slice(17, 20)}-${hex.slice(20, 32)}`;
}

export const prepareFabricatorStorePurchase = onCall({enforceAppCheck: true}, async (request) => {
  if (!request.auth) throw new HttpsError("unauthenticated", "Sign in again to continue.");
  const accountToken = storeAccountToken(request.auth.uid);
  await db.collection("store_account_bindings").doc(accountToken).set({uid: request.auth.uid}, {merge: true});
  return {accountToken};
});

let appleRootsPromise: Promise<Buffer[]> | undefined;

async function appleRootCertificates(): Promise<Buffer[]> {
  appleRootsPromise ??= Promise.all([
    "https://www.apple.com/certificateauthority/AppleRootCA-G2.cer",
    "https://www.apple.com/certificateauthority/AppleRootCA-G3.cer",
  ].map(async (url) => {
    const response = await fetch(url, {signal: AbortSignal.timeout(10000)});
    if (!response.ok) {
      throw new Error(`Apple trust root download failed (${response.status})`);
    }
    return Buffer.from(await response.arrayBuffer());
  })).catch((error) => {
    appleRootsPromise = undefined;
    throw error;
  });
  return appleRootsPromise;
}

async function verifyGooglePurchase(
  token: string,
  requestedProductId?: string,
): Promise<VerifiedStorePurchase> {
  const observedAt = Date.now();
  const auth = new GoogleAuth({
    scopes: ["https://www.googleapis.com/auth/androidpublisher"],
  });
  const client = await auth.getClient();
  const url = "https://androidpublisher.googleapis.com/androidpublisher/v3/" +
    `applications/${FABRICATOR_ANDROID_PACKAGE}/purchases/subscriptionsv2/` +
    `tokens/${encodeURIComponent(token)}`;
  const response = await client.request<Record<string, unknown>>({url});
  const purchase = response.data;
  const state = String(purchase.subscriptionState ?? "");
  const allowedStates = new Set([
    "SUBSCRIPTION_STATE_ACTIVE",
    "SUBSCRIPTION_STATE_IN_GRACE_PERIOD",
    "SUBSCRIPTION_STATE_CANCELED",
  ]);
  const lineItems = Array.isArray(purchase.lineItems) ? purchase.lineItems : [];
  const matching = lineItems.find((item) =>
    requestedProductId ? String((item as Record<string, unknown>).productId ?? "") === requestedProductId :
      Boolean(STORE_PRODUCTS[String((item as Record<string, unknown>).productId ?? "")]),
  ) as Record<string, unknown> | undefined;
  const expiresAt = new Date(String(matching?.expiryTime ?? ""));
  if (!matching || !Number.isFinite(expiresAt.getTime())) {
    throw new HttpsError("failed-precondition", "The Google Play subscription is invalid.");
  }
  return {
    transactionId: token,
    originalTransactionId: token,
    accountToken: String((purchase.externalAccountIdentifiers as Record<string, unknown> | undefined)?.obfuscatedExternalAccountId ?? ""),
    active: allowedStates.has(state) && expiresAt > new Date(),
    observedAt,
    linkedTransactionId: String(purchase.linkedPurchaseToken ?? ""),
    cancelAtPeriodEnd: state === "SUBSCRIPTION_STATE_CANCELED",
    productId: String(matching.productId),
    expiresAt,
    storeEnvironment: purchase.testPurchase ? "sandbox" : "production",
  };
}

async function verifyApplePurchase(
  signedTransaction: string,
  requestedProductId: string,
): Promise<VerifiedStorePurchase> {
  if (signedTransaction.split(".").length !== 3) {
    throw new HttpsError(
      "failed-precondition",
      "This App Store receipt format is unsupported. Update the app and restore purchases.",
    );
  }
  const roots = await appleRootCertificates();
  let decoded: Awaited<ReturnType<SignedDataVerifier["verifyAndDecodeTransaction"]>> | undefined;
  let verifiedEnvironment = "production";
  for (const environment of [Environment.PRODUCTION, Environment.SANDBOX]) {
    try {
      const verifier = new SignedDataVerifier(
        roots,
        true,
        environment,
        FABRICATOR_IOS_BUNDLE,
        environment === Environment.PRODUCTION
          ? fabricatorAppleAppId.value()
          : undefined,
      );
      decoded = await verifier.verifyAndDecodeTransaction(signedTransaction);
      verifiedEnvironment = environment === Environment.PRODUCTION ? "production" : "sandbox";
      break;
    } catch (_) {
      // A sandbox transaction intentionally fails production verification first.
    }
  }
  if (!decoded || decoded.productId !== requestedProductId) {
    throw new HttpsError("failed-precondition", "The App Store transaction is invalid.");
  }
  const expiresAt = new Date(decoded.expiresDate ?? 0);
  if (!Number.isFinite(expiresAt.getTime())) {
    throw new HttpsError("failed-precondition", "The App Store subscription is invalid.");
  }
  const transactionId = String(decoded.transactionId ?? "").trim();
  if (!transactionId) {
    throw new HttpsError("failed-precondition", "The App Store transaction has no identifier.");
  }
  return {
    transactionId,
    originalTransactionId: String(decoded.originalTransactionId ?? transactionId),
    accountToken: String(decoded.appAccountToken ?? "").toLowerCase(),
    active: !decoded.revocationDate && expiresAt > new Date(),
    observedAt: Number(decoded.signedDate ?? 0),
    cancelAtPeriodEnd: false,
    productId: requestedProductId,
    expiresAt,
    storeEnvironment: verifiedEnvironment,
  };
}

export async function applyVerifiedPurchase(uid: string, platform: string, verified: VerifiedStorePurchase): Promise<boolean> {
  const plan = STORE_PRODUCTS[verified.productId];
  if (!plan) throw new HttpsError("invalid-argument", "Unknown subscription product.");
  const purchaseKey = `${platform}_${verified.transactionId}`.replace(/[^A-Za-z0-9_-]/g, "_").slice(0, 1400);
  const chainKey = createHash("sha256").update(`${platform}:${verified.storeEnvironment}:${verified.originalTransactionId}`).digest("hex");
  const purchaseRef = db.collection("verified_store_purchases").doc(purchaseKey);
  const originalKey = `${platform}_${verified.originalTransactionId}`.replace(/[^A-Za-z0-9_-]/g, "_").slice(0, 1400);
  const originalRef = db.collection("verified_store_purchases").doc(originalKey);
  const chainRef = db.collection("store_purchase_chains").doc(chainKey);
  const subscriptionRef = db.collection("fabricator_subscriptions").doc(uid);
  return db.runTransaction(async (transaction) => {
    const [existing, chain, subscription, original] = await transaction.getAll(purchaseRef, chainRef, subscriptionRef, originalRef);
    const linkedKey = verified.linkedTransactionId
      ? `${platform}_${verified.linkedTransactionId}`.replace(/[^A-Za-z0-9_-]/g, "_").slice(0, 1400) : "";
    const linked = linkedKey ? await transaction.get(db.collection("verified_store_purchases").doc(linkedKey)) : null;
    const linkedChainKey = verified.linkedTransactionId ? createHash("sha256").update(
      `${platform}:${verified.storeEnvironment}:${linked?.data()?.originalTransactionId ?? verified.linkedTransactionId}`,
    ).digest("hex") : "";
    const linkedChain = linkedChainKey ? await transaction.get(db.collection("store_purchase_chains").doc(linkedChainKey)) : null;
    if ((linked?.exists && linked.data()?.uid !== uid) || (linkedChain?.exists && linkedChain.data()?.uid !== uid)) {
      throw new HttpsError("already-exists", "The replaced subscription belongs to another account.");
    }
    for (const record of [existing, chain, original]) {
      if (record.exists && record.data()?.uid !== uid) throw new HttpsError("already-exists", "This store purchase belongs to another account.");
    }
    // Unbound legacy receipts may only restore an ownership already established by the server.
    if (verified.accountToken !== storeAccountToken(uid) &&
        !(verified.accountToken === "" && (existing.data()?.uid === uid || chain.data()?.uid === uid || original.data()?.uid === uid))) {
      throw new HttpsError("permission-denied", "This purchase is not bound to the signed-in account.");
    }
    if (chain.data()?.replacedBy) return false;
    if (Number(chain.data()?.observedAt ?? 0) >= verified.observedAt) {
      const end = chain.data()?.expiresAt;
      return chain.data()?.active === true && end instanceof admin.firestore.Timestamp && end.toMillis() > Date.now();
    }
    const now = admin.firestore.Timestamp.now();
    const record = {uid, platform, productId: verified.productId, transactionId: verified.transactionId,
      originalTransactionId: verified.originalTransactionId, environment: verified.storeEnvironment ?? null,
      observedAt: verified.observedAt, active: verified.active,
      expiresAt: admin.firestore.Timestamp.fromDate(verified.expiresAt), verifiedAt: now};
    transaction.set(purchaseRef, record, {merge: true});
    transaction.set(chainRef, record, {merge: true});
    const current = subscription.data() ?? {};
    const sameChain = current.storeChainKey === chainKey || current.storeTransactionId === verified.transactionId;
    const currentEnd = current.currentPeriodEndAt instanceof admin.firestore.Timestamp ? current.currentPeriodEndAt.toMillis() : 0;
    const replacesCurrent = verified.active && linkedChainKey &&
      (current.storeChainKey === linkedChainKey || current.storeTransactionId === verified.linkedTransactionId);
    if (verified.active && linkedChainKey && linkedChainKey !== chainKey) {
      transaction.set(db.collection("store_purchase_chains").doc(linkedChainKey), {uid, replacedBy: chainKey}, {merge: true});
    }
    // An old/refunded chain cannot revoke a newer subscription on the same account.
    if (!sameChain && !replacesCurrent && current.storeChainKey && (!verified.active || currentEnd > verified.expiresAt.getTime())) return verified.active;
    transaction.set(subscriptionRef, {
      status: verified.active ? "active" : "expired", planId: plan.planId, planLabel: plan.label,
      planInterval: plan.interval, billingProvider: platform === "ios" ? "apple_app_store" : "google_play",
      storeProductId: verified.productId, storeTransactionId: verified.transactionId, storeChainKey: chainKey,
      currentPeriodEndAt: record.expiresAt, graceEndsAt: null,
      paymentStatus: verified.active ? "verified" : "expired",
      cancelAtPeriodEnd: verified.cancelAtPeriodEnd, updatedAt: now,
    }, {merge: true});
    transaction.set(subscriptionRef.collection("events").doc(`${chainKey}_${verified.observedAt}`), {
      eventType: "store_purchase_reconciled", fabricatorId: uid, platform, productId: verified.productId,
      transactionId: verified.transactionId, afterStatus: verified.active ? "active" : "expired", createdAt: now,
    });
    return verified.active;
  });
}

// Legacy clients omit this hint; signed store ownership is still checked by
// applyVerifiedPurchase. A supplied mismatching identity always fails closed.
export function validatePurchaseInitiator(uid: string, initiatingUid: unknown): void {
  if (initiatingUid !== undefined && initiatingUid !== uid) {
    throw new HttpsError("permission-denied", "The purchase account changed. Sign in to the original account.");
  }
}

export const verifyFabricatorStoreSubscription = onCall(
  {enforceAppCheck: true},
  async (request) => {
    const uid = request.auth?.uid;
    if (!uid) {
      throw new HttpsError("unauthenticated", "Sign in again to continue.");
    }
    validatePurchaseInitiator(uid, request.data?.initiatingUid);
    const platform = String(request.data?.platform ?? "").trim().toLowerCase();
    const productId = String(request.data?.productId ?? "").trim();
    const verificationData = String(request.data?.verificationData ?? "").trim();
    const plan = STORE_PRODUCTS[productId];
    if (!plan || !verificationData || !["android", "ios"].includes(platform)) {
      throw new HttpsError("invalid-argument", "A valid store purchase is required.");
    }

    const verified = platform === "android"
      ? await verifyGooglePurchase(verificationData, productId)
      : await verifyApplePurchase(verificationData, productId);
    const active = await applyVerifiedPurchase(uid, platform, verified);
    if (!active) throw new HttpsError("failed-precondition", "The subscription is no longer active.");

    return {
      verified: true,
      planId: plan.planId,
      currentPeriodEndAt: verified.expiresAt.toISOString(),
    };
  },
);

async function purchaseOwner(platform: string, purchase: VerifiedStorePurchase): Promise<string> {
  if (purchase.accountToken) {
    const binding = await db.collection("store_account_bindings").doc(purchase.accountToken).get();
    if (binding.exists) return String(binding.data()?.uid ?? "");
  }
  const chainKey = createHash("sha256").update(`${platform}:${purchase.storeEnvironment}:${purchase.originalTransactionId}`).digest("hex");
  const chain = await db.collection("store_purchase_chains").doc(chainKey).get();
  if (chain.exists) return String(chain.data()?.uid ?? "");
  const key = `${platform}_${purchase.transactionId}`.replace(/[^A-Za-z0-9_-]/g, "_").slice(0, 1400);
  const existing = await db.collection("verified_store_purchases").doc(key).get();
  if (existing.exists) return String(existing.data()?.uid ?? "");
  const originalKey = `${platform}_${purchase.originalTransactionId}`.replace(/[^A-Za-z0-9_-]/g, "_").slice(0, 1400);
  const original = await db.collection("verified_store_purchases").doc(originalKey).get();
  return String(original.data()?.uid ?? "");
}

function recoveryKey(platform: string, purchase: VerifiedStorePurchase): string {
  return createHash("sha256").update(`${platform}:${purchase.storeEnvironment}:${purchase.originalTransactionId}`).digest("hex");
}

export async function reconcileVerifiedStoreNotification(platform: string, purchase: VerifiedStorePurchase): Promise<boolean> {
  const ref = db.collection("store_notification_recovery").doc(recoveryKey(platform, purchase));
  const uid = await purchaseOwner(platform, purchase);
  if (uid) {
    await applyVerifiedPurchase(uid, platform, {...purchase,
      active: purchase.active && purchase.expiresAt.getTime() > Date.now()});
    await db.runTransaction(async (transaction) => {
      const pending = await transaction.get(ref);
      if (pending.exists && Number(pending.data()?.observedAt ?? 0) <= purchase.observedAt) {
        transaction.update(ref, {status: "resolved", resolvedAt: admin.firestore.FieldValue.serverTimestamp()});
      }
    });
    return true;
  }
  const queued = await db.runTransaction(async (transaction) => {
    const previous = await transaction.get(ref);
    if (previous.exists && Number(previous.data()?.observedAt ?? 0) >= purchase.observedAt) return false;
    transaction.set(ref, {platform, status: "pending", observedAt: purchase.observedAt,
      purchase: {...purchase, expiresAt: purchase.expiresAt.toISOString()},
      attempts: 0, createdAt: admin.firestore.FieldValue.serverTimestamp()});
    return true;
  });
  if (queued) logger.warn("store_notification_owner_pending", {recoveryId: ref.id, platform});
  return false;
}

export async function retryPendingStoreNotifications(): Promise<void> {
  const pending = await db.collection("store_notification_recovery").where("status", "==", "pending").limit(50).get();
  for (const entry of pending.docs) {
    const data = entry.data();
    let resolved = false;
    try {
      // Play state can change without a later notification; refresh it before replay.
      const purchase: VerifiedStorePurchase = data.platform === "android"
        ? await verifyGooglePurchase(data.purchase.transactionId)
        : {...data.purchase, expiresAt: new Date(data.purchase.expiresAt)};
      const uid = await purchaseOwner(data.platform, purchase);
      if (uid) {
        await applyVerifiedPurchase(uid, data.platform, {...purchase,
          active: purchase.active && purchase.expiresAt.getTime() > Date.now()});
        resolved = true;
      }
    } catch {
      logger.warn("store_notification_recovery_retry_failed", {recoveryId: entry.id});
    }
    await db.runTransaction(async (transaction) => {
      const current = await transaction.get(entry.ref);
      // Do not acknowledge or age out a newer notification that arrived during replay.
      if (current.data()?.status !== "pending" || current.data()?.observedAt !== data.observedAt) return;
      const attempts = Number(current.data()?.attempts ?? 0) + 1;
      const status = resolved ? "resolved" : attempts >= 24 ? "manual_review" : "pending";
      transaction.update(entry.ref, {status, attempts, lastAttemptAt: admin.firestore.FieldValue.serverTimestamp()});
    });
    if (!resolved && Number(data.attempts ?? 0) >= 23) {
      logger.error("store_notification_manual_review_required", {recoveryId: entry.id, platform: data.platform});
    }
  }
}

export const recoverFabricatorStoreNotifications = onSchedule(
  {schedule: "every 60 minutes", timeoutSeconds: 300, maxInstances: 1},
  retryPendingStoreNotifications,
);

export const fabricatorPlaySubscriptionNotification = onMessagePublished(
  {topic: "fabricator-play-subscriptions", retry: true},
  async (event) => {
    const payload = event.data.message.json;
    if (payload.packageName !== FABRICATOR_ANDROID_PACKAGE) return;
    const token = String(payload.subscriptionNotification?.purchaseToken ?? payload.voidedPurchaseNotification?.purchaseToken ?? "");
    if (!token) return;
    // Notification types are hints, never entitlement evidence. Always query Play.
    const verified = await verifyGooglePurchase(token);
    await reconcileVerifiedStoreNotification("android", verified);
  },
);

export const fabricatorAppleSubscriptionNotification = onRequest(async (request, response) => {
  if (request.method !== "POST") { response.sendStatus(405); return; }
  const signedPayload = String(request.body?.signedPayload ?? "");
  if (!signedPayload || signedPayload.length > 200000) { response.sendStatus(400); return; }
  const roots = await appleRootCertificates();
  let decoded: Awaited<ReturnType<SignedDataVerifier["verifyAndDecodeNotification"]>> | undefined;
  let trustedVerifier: SignedDataVerifier | undefined;
  for (const environment of [Environment.PRODUCTION, Environment.SANDBOX]) {
    const verifier = new SignedDataVerifier(roots, true, environment, FABRICATOR_IOS_BUNDLE,
      environment === Environment.PRODUCTION ? fabricatorAppleAppId.value() : undefined);
    try {
      decoded = await verifier.verifyAndDecodeNotification(signedPayload);
      trustedVerifier = verifier;
      break;
    } catch (_) { /* Try the other store environment, never unsigned input. */ }
  }
  if (!decoded || !trustedVerifier) { response.sendStatus(400); return; }
  const signedTransaction = decoded.data?.signedTransactionInfo;
  if (!signedTransaction) { response.sendStatus(200); return; }
  const transaction = await trustedVerifier.verifyAndDecodeTransaction(signedTransaction);
  const productId = String(transaction.productId ?? "");
  if (!STORE_PRODUCTS[productId]) { response.sendStatus(200); return; }
  const verified = await verifyApplePurchase(signedTransaction, productId);
  verified.observedAt = Number(decoded.signedDate ?? verified.observedAt);
  if (decoded.data?.signedRenewalInfo) {
    const renewal = await trustedVerifier.verifyAndDecodeRenewalInfo(decoded.data.signedRenewalInfo);
    verified.cancelAtPeriodEnd = renewal.autoRenewStatus === 0;
    if (decoded.data.status === 4 && Number(renewal.gracePeriodExpiresDate ?? 0) > Date.now()) {
      verified.expiresAt = new Date(renewal.gracePeriodExpiresDate!);
      verified.active = true;
    }
  }
  if (decoded.data?.status && ![1, 4].includes(decoded.data.status)) verified.active = false;
  await reconcileVerifiedStoreNotification("ios", verified);
  response.sendStatus(200);
});
