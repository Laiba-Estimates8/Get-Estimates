import * as admin from "firebase-admin";
import {HttpsError, onCall} from "firebase-functions/v2/https";

const db = admin.firestore();
const PROJECT_OWNER_UID = "s2agUHKHhqgYRK8RVCRP60Axqvk2";

type PurchaseLine = {
  productId: string;
  quantity: number;
  title: string;
  subtitle: string;
  previewImageUrl: string;
  categoryId: "architecture";
  unitPricePkr: number;
  linePricePkr: number;
};

function asString(value: unknown): string {
  return String(value ?? "").trim();
}

function roleKey(value: unknown): string {
  return asString(value).toLowerCase().replace(/[_\s-]/g, "");
}

function asNumber(value: unknown, fallback = 0): number {
  if (typeof value === "number" && Number.isFinite(value)) return value;
  if (typeof value === "string") {
    const parsed = Number(value.trim());
    if (Number.isFinite(parsed)) return parsed;
  }
  return fallback;
}

function safeOperationId(value: unknown): string {
  const normalized = asString(value).replace(/[^a-zA-Z0-9_-]/g, "");
  if (normalized.length < 12 || normalized.length > 96) {
    throw new HttpsError("invalid-argument", "A valid client operation id is required.");
  }
  return normalized;
}

function isArchitectureProduct(data: Record<string, unknown>): boolean {
  const categoryId = asString(data.categoryId).toLowerCase();
  const category = asString(data.category).toLowerCase();
  const tags = Array.isArray(data.tags)
    ? data.tags.map((value) => asString(value).toLowerCase())
    : [];
  return categoryId === "architecture" ||
    category === "architecture" ||
    tags.includes("home_category:architecture");
}

function productPricePkr(data: Record<string, unknown>): number {
  const price = Math.trunc(asNumber(data.price));
  if (price <= 0 || price > 100_000_000) {
    throw new HttpsError("failed-precondition", "A selected design has no valid checkout price.");
  }
  return price;
}

function userHasPaidTerm(
  purchasedAssetStrings: unknown,
  productId: string,
  termIndex: number,
): boolean {
  if (!Array.isArray(purchasedAssetStrings)) return false;
  for (const raw of purchasedAssetStrings) {
    if (typeof raw !== "string") continue;
    try {
      const decoded = JSON.parse(raw) as Record<string, unknown>;
      if (asString(decoded.p) !== productId) continue;
      const terms = asString(decoded.pt)
        .split(",")
        .map((value) => Number(value.trim()));
      return terms.includes(termIndex);
    } catch (_) {
      continue;
    }
  }
  return false;
}

function isPaymentReviewer(uid: string, data: Record<string, unknown>): boolean {
  const allowed = new Set([
    "superadmin",
    "cto",
    "operationsmanager",
    "admin",
    "financeaccounts",
  ]);
  if (uid === PROJECT_OWNER_UID || data.isAdmin === true) return true;
  const role = roleKey(data.role);
  const roles = Array.isArray(data.roles)
    ? data.roles.map(roleKey)
    : [];
  return allowed.has(role) || roles.some((value) => allowed.has(value));
}

function mergePurchasedAssetStrings(
  existingValue: unknown,
  lines: PurchaseLine[],
  architectureTermIndex: number,
): string[] {
  const existing = Array.isArray(existingValue)
    ? existingValue.filter((value): value is string => typeof value === "string")
    : [];
  const byProductId = new Map<string, Record<string, unknown>>();
  const passthrough: string[] = [];
  for (const raw of existing) {
    try {
      const decoded = JSON.parse(raw) as Record<string, unknown>;
      const productId = asString(decoded.p);
      if (productId) {
        byProductId.set(productId, decoded);
      } else {
        passthrough.push(raw);
      }
    } catch (_) {
      passthrough.push(raw);
    }
  }

  const purchasedAtMs = Date.now();
  for (const line of lines) {
    const previous = byProductId.get(line.productId) ?? {};
    const paidTerms = new Set<number>();
    for (const rawTerm of asString(previous.pt).split(",")) {
      const parsed = Number(rawTerm.trim());
      if (parsed === 1 || parsed === 2) paidTerms.add(parsed);
    }
    paidTerms.add(architectureTermIndex);
    const sortedTerms = [...paidTerms].sort();
    byProductId.set(line.productId, {
      ...previous,
      p: line.productId,
      t: line.title,
      s: line.subtitle,
      u: line.previewImageUrl,
      a: previous.a ?? purchasedAtMs,
      c: line.unitPricePkr,
      cat: "architecture",
      pt: sortedTerms.join(","),
      fp: line.linePricePkr,
    });
  }
  return [...passthrough, ...[...byProductId.values()].map((value) => JSON.stringify(value))];
}

export const submitHomeownerPurchaseOrder = onCall(
  {enforceAppCheck: true},
  async (request) => {
    const uid = request.auth?.uid;
    if (!uid) throw new HttpsError("unauthenticated", "Sign in to submit payment proof.");

    const clientOperationId = safeOperationId(request.data?.clientOperationId);
    const proofStoragePath = asString(request.data?.proofStoragePath);
    const architectureTermIndex = Math.trunc(asNumber(request.data?.architectureTermIndex));
    if (![1, 2].includes(architectureTermIndex)) {
      throw new HttpsError("invalid-argument", "A valid architecture payment term is required.");
    }
    const expectedPrefix = `homeowners/purchase_orders/payment_proofs/${uid}/${clientOperationId}/`;
    if (!proofStoragePath.startsWith(expectedPrefix)) {
      throw new HttpsError("permission-denied", "Payment proof path does not belong to this account.");
    }

    const rawItems = request.data?.items;
    if (!Array.isArray(rawItems) || rawItems.length < 1 || rawItems.length > 25) {
      throw new HttpsError("invalid-argument", "Select between 1 and 25 designs.");
    }
    const requestedItems = rawItems.map((raw) => {
      const record = (raw ?? {}) as Record<string, unknown>;
      const productId = asString(record.productId);
      const quantity = Math.trunc(asNumber(record.quantity, 1));
      if (!/^[a-zA-Z0-9_-]{1,160}$/.test(productId) || quantity < 1 || quantity > 20) {
        throw new HttpsError("invalid-argument", "An order item is invalid.");
      }
      return {productId, quantity};
    });
    if (new Set(requestedItems.map((item) => item.productId)).size !== requestedItems.length) {
      throw new HttpsError("invalid-argument", "Duplicate order items are not allowed.");
    }

    const proofFile = admin.storage().bucket().file(proofStoragePath);
    const [proofExists] = await proofFile.exists();
    if (!proofExists) throw new HttpsError("not-found", "Payment proof upload was not found.");
    const [proofMetadata] = await proofFile.getMetadata();
    const proofSize = Number(proofMetadata.size ?? 0);
    const proofType = asString(proofMetadata.contentType).toLowerCase();
    if (!Number.isFinite(proofSize) || proofSize <= 0 || proofSize > 10 * 1024 * 1024 || !proofType.startsWith("image/")) {
      throw new HttpsError("invalid-argument", "Payment proof must be an image no larger than 10 MB.");
    }
    if (asString(proofMetadata.metadata?.ownerUid) !== uid ||
        asString(proofMetadata.metadata?.clientOperationId) !== clientOperationId) {
      throw new HttpsError("permission-denied", "Payment proof ownership metadata is invalid.");
    }

    const productRefs = requestedItems.map((item) => db.collection("products").doc(item.productId));
    const [userSnap, ...productSnaps] = await Promise.all([
      db.collection("users").doc(uid).get(),
      ...productRefs.map((ref) => ref.get()),
    ]);
    if (!userSnap.exists) throw new HttpsError("failed-precondition", "Complete your homeowner profile first.");
    const userData = (userSnap.data() ?? {}) as Record<string, unknown>;
    const role = asString(userData.role).toLowerCase();
    const roles = Array.isArray(userData.roles)
      ? userData.roles.map((value) => asString(value).toLowerCase())
      : [];
    if (!["homeowner", "home_owner", "homeowneruser"].includes(role) &&
        !roles.some((value) => ["homeowner", "home_owner", "homeowneruser"].includes(value))) {
      throw new HttpsError("permission-denied", "A homeowner account is required.");
    }

    const lines: PurchaseLine[] = productSnaps.map((snap, index) => {
      if (!snap.exists) throw new HttpsError("not-found", "A selected design is unavailable.");
      const data = (snap.data() ?? {}) as Record<string, unknown>;
      if (!isArchitectureProduct(data)) {
        throw new HttpsError("failed-precondition", "Only Architecture designs can be purchased here.");
      }
      const status = asString(data.status).toLowerCase();
      const active = data.active;
      if ((status && !["active", "published", "live"].includes(status)) || active === false) {
        throw new HttpsError("failed-precondition", "A selected design is not currently available.");
      }
      const unitPricePkr = productPricePkr(data);
      const quantity = requestedItems[index]!.quantity;
      return {
        productId: snap.id,
        quantity,
        title: asString(data.title) || "Architecture design",
        subtitle: asString(data.subCategory ?? data.subCategoryId),
        previewImageUrl: asString(data.imageUrl ?? data.thumbnailUrl),
        categoryId: "architecture" as const,
        unitPricePkr,
        linePricePkr: unitPricePkr * quantity,
      };
    });
    if (architectureTermIndex === 2 &&
        lines.some((line) => !userHasPaidTerm(userData.purchasedAssetStrings, line.productId, 1))) {
      throw new HttpsError("failed-precondition", "Term 1 must be approved before Term 2 can be submitted.");
    }

    const fullSubtotalPkr = lines.reduce((sum, line) => sum + line.linePricePkr, 0);
    const termDuePkr = Math.round(fullSubtotalPkr * 0.5);
    const taxRatePercent = 13;
    const taxPkr = Math.round(termDuePkr * taxRatePercent / 100);
    const totalDuePkr = termDuePkr + taxPkr;
    const orderId = `${uid}_${clientOperationId}`;
    const orderRef = db.collection("homeowner_purchase_orders").doc(orderId);
    const now = admin.firestore.FieldValue.serverTimestamp();
    const result = await db.runTransaction(async (transaction) => {
      const existing = await transaction.get(orderRef);
      if (existing.exists) {
        const data = existing.data() ?? {};
        if (asString(data.ownerUid) !== uid || asString(data.clientOperationId) !== clientOperationId) {
          throw new HttpsError("already-exists", "Order id is already in use.");
        }
        return {orderId, status: asString(data.status), revision: asNumber(data.revision, 1), idempotentReplay: true};
      }
      transaction.create(orderRef, {
        orderId,
        ownerUid: uid,
        clientOperationId,
        status: "submitted",
        revision: 1,
        paymentMethod: "manual_transfer",
        homeownerSnapshot: {
          displayName: asString(userData.displayName ?? userData.name ?? userData.fullName),
          phoneNumber: asString(userData.phoneNumber ?? userData.phone),
          email: asString(userData.email),
        },
        paymentProofImagePath: proofStoragePath,
        paymentProofFileName: proofStoragePath.split("/").pop() ?? "payment_proof",
        architectureTermIndex,
        items: lines,
        fullSubtotalPkr,
        termDuePkr,
        taxRatePercent,
        taxPkr,
        totalDuePkr,
        currency: "PKR",
        submittedAt: now,
        createdAt: now,
        updatedAt: now,
      });
      return {orderId, status: "submitted", revision: 1, idempotentReplay: false};
    });
    return result;
  },
);

export const reviewHomeownerPurchaseOrder = onCall(
  async (request) => {
    const reviewerUid = request.auth?.uid;
    if (!reviewerUid) throw new HttpsError("unauthenticated", "Sign in again to continue.");
    const orderId = asString(request.data?.orderId);
    const decision = asString(request.data?.decision).toLowerCase();
    const reviewNote = asString(request.data?.reviewNote).slice(0, 1000);
    const expectedRevision = Math.trunc(asNumber(request.data?.expectedRevision));
    if (!orderId || !["approved", "rejected"].includes(decision) || expectedRevision < 1) {
      throw new HttpsError("invalid-argument", "Order, decision, and revision are required.");
    }

    const reviewerSnap = await db.collection("users").doc(reviewerUid).get();
    if (!isPaymentReviewer(reviewerUid, (reviewerSnap.data() ?? {}) as Record<string, unknown>)) {
      throw new HttpsError("permission-denied", "This account cannot review homeowner payments.");
    }
    const orderRef = db.collection("homeowner_purchase_orders").doc(orderId);
    const eventRef = db.collection("homeowner_purchase_order_events").doc();
    return db.runTransaction(async (transaction) => {
      const orderSnap = await transaction.get(orderRef);
      if (!orderSnap.exists) throw new HttpsError("not-found", "Purchase order was not found.");
      const order = (orderSnap.data() ?? {}) as Record<string, unknown>;
      const revision = Math.trunc(asNumber(order.revision, 1));
      if (revision !== expectedRevision) throw new HttpsError("aborted", "Order changed. Refresh and review again.");
      if (asString(order.status) !== "submitted") {
        throw new HttpsError("failed-precondition", "Only submitted orders can be reviewed.");
      }
      const ownerUid = asString(order.ownerUid);
      const userRef = db.collection("users").doc(ownerUid);
      const userSnap = await transaction.get(userRef);
      if (!userSnap.exists) throw new HttpsError("not-found", "Homeowner account was not found.");
      const lines = Array.isArray(order.items) ? order.items as PurchaseLine[] : [];
      const architectureTermIndex = Math.trunc(asNumber(order.architectureTermIndex));
      if (decision === "approved") {
        const merged = mergePurchasedAssetStrings(
          userSnap.data()?.purchasedAssetStrings,
          lines,
          architectureTermIndex,
        );
        transaction.set(userRef, {
          purchasedAssetStrings: merged,
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        }, {merge: true});
      }
      const nextRevision = revision + 1;
      transaction.update(orderRef, {
        status: decision,
        revision: nextRevision,
        reviewNote,
        reviewedBy: reviewerUid,
        reviewedAt: admin.firestore.FieldValue.serverTimestamp(),
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      });
      transaction.create(eventRef, {
        orderId,
        ownerUid,
        type: decision,
        reviewerUid,
        reviewNote,
        revision: nextRevision,
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
      });
      const notificationRef = db.collection("notifications").doc();
      transaction.create(notificationRef, {
        userId: ownerUid,
        targetUserId: ownerUid,
        title: decision === "approved" ? "Payment approved" : "Payment proof needs attention",
        body: decision === "approved"
          ? "Your Architecture purchase is now available in My Assets."
          : "Your Architecture payment proof was not approved. Please contact support.",
        type: "homeowner_purchase_order",
        relatedId: orderId,
        read: false,
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
      });
      return {orderId, status: decision, revision: nextRevision};
    });
  },
);
