import * as admin from "firebase-admin";
import {
  Environment,
  SignedDataVerifier,
} from "@apple/app-store-server-library";
import {GoogleAuth} from "google-auth-library";
import {HttpsError, onCall} from "firebase-functions/v2/https";
import {defineInt} from "firebase-functions/params";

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

type VerifiedStorePurchase = {
  transactionId: string;
  productId: string;
  expiresAt: Date;
  storeEnvironment?: string;
};

let appleRootsPromise: Promise<Buffer[]> | undefined;

async function appleRootCertificates(): Promise<Buffer[]> {
  appleRootsPromise ??= Promise.all([
    "https://www.apple.com/certificateauthority/AppleRootCA-G2.cer",
    "https://www.apple.com/certificateauthority/AppleRootCA-G3.cer",
  ].map(async (url) => {
    const response = await fetch(url);
    if (!response.ok) {
      throw new Error(`Apple trust root download failed (${response.status})`);
    }
    return Buffer.from(await response.arrayBuffer());
  }));
  return appleRootsPromise;
}

async function verifyGooglePurchase(
  token: string,
  requestedProductId: string,
): Promise<VerifiedStorePurchase> {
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
  if (!allowedStates.has(state)) {
    throw new HttpsError("failed-precondition", "The Google Play subscription is not active.");
  }
  const lineItems = Array.isArray(purchase.lineItems) ? purchase.lineItems : [];
  const matching = lineItems.find((item) =>
    String((item as Record<string, unknown>).productId ?? "") === requestedProductId,
  ) as Record<string, unknown> | undefined;
  const expiresAt = new Date(String(matching?.expiryTime ?? ""));
  if (!matching || !Number.isFinite(expiresAt.getTime()) || expiresAt <= new Date()) {
    throw new HttpsError("failed-precondition", "The Google Play subscription has expired.");
  }
  return {
    transactionId: token,
    productId: requestedProductId,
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
  if (!decoded || decoded.productId !== requestedProductId || decoded.revocationDate) {
    throw new HttpsError("failed-precondition", "The App Store transaction is invalid.");
  }
  const expiresAt = new Date(decoded.expiresDate ?? 0);
  if (!Number.isFinite(expiresAt.getTime()) || expiresAt <= new Date()) {
    throw new HttpsError("failed-precondition", "The App Store subscription has expired.");
  }
  const transactionId = String(decoded.transactionId ?? "").trim();
  if (!transactionId) {
    throw new HttpsError("failed-precondition", "The App Store transaction has no identifier.");
  }
  return {
    transactionId,
    productId: requestedProductId,
    expiresAt,
    storeEnvironment: verifiedEnvironment,
  };
}

export const verifyFabricatorStoreSubscription = onCall(
  {enforceAppCheck: true},
  async (request) => {
    const uid = request.auth?.uid;
    if (!uid) {
      throw new HttpsError("unauthenticated", "Sign in again to continue.");
    }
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
    const purchaseKey = `${platform}_${verified.transactionId}`
      .replace(/[^A-Za-z0-9_-]/g, "_")
      .slice(0, 1400);
    const purchaseRef = db.collection("verified_store_purchases").doc(purchaseKey);
    const subscriptionRef = db.collection("fabricator_subscriptions").doc(uid);
    const eventRef = subscriptionRef.collection("events").doc();
    const now = admin.firestore.Timestamp.now();

    await db.runTransaction(async (transaction) => {
      const existing = await transaction.get(purchaseRef);
      const existingUid = String(existing.data()?.uid ?? "").trim();
      if (existing.exists && existingUid !== uid) {
        throw new HttpsError("already-exists", "This store purchase belongs to another account.");
      }
      transaction.set(purchaseRef, {
        uid,
        platform,
        productId,
        transactionId: verified.transactionId,
        environment: verified.storeEnvironment ?? null,
        expiresAt: admin.firestore.Timestamp.fromDate(verified.expiresAt),
        verifiedAt: now,
      }, {merge: true});
      transaction.set(subscriptionRef, {
        status: "active",
        planId: plan.planId,
        planLabel: plan.label,
        planInterval: plan.interval,
        billingProvider: platform === "ios" ? "apple_app_store" : "google_play",
        storeProductId: productId,
        storeTransactionId: verified.transactionId,
        currentPeriodEndAt: admin.firestore.Timestamp.fromDate(verified.expiresAt),
        graceEndsAt: null,
        paymentStatus: "verified",
        cancelAtPeriodEnd: false,
        updatedAt: now,
      }, {merge: true});
      transaction.set(eventRef, {
        eventType: "store_purchase_verified",
        fabricatorId: uid,
        platform,
        productId,
        transactionId: verified.transactionId,
        afterStatus: "active",
        createdAt: now,
      });
    });

    return {
      verified: true,
      planId: plan.planId,
      currentPeriodEndAt: verified.expiresAt.toISOString(),
    };
  },
);
