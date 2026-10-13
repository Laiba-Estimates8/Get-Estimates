import * as admin from "firebase-admin";
import {logger} from "firebase-functions";
import {onDocumentCreated} from "firebase-functions/v2/firestore";
import {HttpsError, onCall} from "firebase-functions/v2/https";
import {AUTO_LAYOUT_VERSION_ID, buildLayoutConceptPdf, LayoutPlanBriefInput} from "./layout_plan_pdf";
import {LayoutPlanFeasibilityError} from "./layout_plan_geometry";

if (!admin.apps.length) admin.initializeApp();

const db = admin.firestore();
const VERSION_ID = AUTO_LAYOUT_VERSION_ID;
const VERSION_TITLE = "Automatic starter layout concept";
const VERSION_NOTES = "Automatically generated from your requirements. This is a preliminary concept, not construction documentation. Ask a qualified architect or engineer to verify dimensions, structure and local requirements.";

function validBrief(value: unknown): value is LayoutPlanBriefInput {
  if (!value || typeof value !== "object") return false;
  const b = value as Record<string, unknown>;
  const textFields = ["city", "roadSide"];
  if (textFields.some((key) => typeof b[key] !== "string")) return false;
  if (!(b.unit === "ft" || b.unit === "m")) return false;
  if (!(b.roadSide === "North" || b.roadSide === "South" || b.roadSide === "East" || b.roadSide === "West" || b.roadSide === "Not sure")) return false;
  if (String(b.city).trim().length < 1 || String(b.city).length > 100) return false;
  const ranges: Record<string, [number, number]> = {
    width: [0.01, 1000], depth: [0.01, 1000], floors: [1, 4],
    bedrooms: [1, 20], bathrooms: [1, 20], kitchens: [1, 10],
    parking: [0, 10], household: [1, 50],
  };
  for (const [key, [min, max]] of Object.entries(ranges)) {
    const number = b[key];
    if (typeof number !== "number" || !Number.isFinite(number) || number < min || number > max) return false;
    if (key !== "width" && key !== "depth" && !Number.isInteger(number)) return false;
  }
  return true;
}

type GenerationResult = {status: "ready" | "generating"; versionId?: string};

async function generateForRequest(planId: string, expectedOwner?: string): Promise<GenerationResult> {
  const ref = db.doc(`layout_plan_requests/${planId}`);
  const versionRef = ref.collection("versions").doc(VERSION_ID);
  const initial = await db.runTransaction(async (transaction) => {
    const [requestSnap, versionSnap] = await Promise.all([
      transaction.get(ref), transaction.get(versionRef),
    ]);
    if (!requestSnap.exists) throw new HttpsError("not-found", "Layout request was not found.");
    const requestData = requestSnap.data() ?? {};
    const ownerUid = typeof requestData.ownerUid === "string" ? requestData.ownerUid : "";
    if (!ownerUid || (expectedOwner && ownerUid !== expectedOwner)) {
      throw new HttpsError("permission-denied", "This layout request belongs to another account.");
    }
    const latestVersionId = typeof requestData.latestVersionId === "string" ? requestData.latestVersionId : "";
    if (latestVersionId && latestVersionId !== VERSION_ID) return {done: true as const, versionId: latestVersionId};
    if (versionSnap.exists) return {done: true as const, versionId: VERSION_ID};
    if (requestData.status === "completed" || requestData.status === "revision_requested") {
      throw new HttpsError("failed-precondition", "This request already has a customer response.");
    }
    if (!validBrief(requestData.brief)) {
      throw new HttpsError("failed-precondition", "The saved requirements are not valid for automatic layout generation.");
    }
    transaction.update(ref, {
      status: "in_design",
      autoGeneration: {status: "generating", version: VERSION_ID},
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
    return {done: false as const, ownerUid, brief: requestData.brief};
  });

  if (initial.done) return {status: "ready", versionId: initial.versionId};

  const brief = initial.brief;
  const pdfPath = `layout_plans/${initial.ownerUid}/${planId}/deliveries/${VERSION_ID}.pdf`;
  const file = admin.storage().bucket().file(pdfPath);
  try {
    const pdf = buildLayoutConceptPdf(brief);
    if (pdf.length > 20 * 1024 * 1024) throw new Error("Generated concept exceeds the delivery limit.");
    const [exists] = await file.exists();
    if (!exists) {
      await file.save(pdf, {
        resumable: false,
        metadata: {contentType: "application/pdf", cacheControl: "private, no-store"},
      });
    }

    return await db.runTransaction(async (transaction) => {
      const [requestSnap, versionSnap] = await Promise.all([
        transaction.get(ref), transaction.get(versionRef),
      ]);
      if (!requestSnap.exists) throw new HttpsError("not-found", "Layout request was not found.");
      const requestData = requestSnap.data() ?? {};
      const ownerUid = typeof requestData.ownerUid === "string" ? requestData.ownerUid : "";
      if (ownerUid !== initial.ownerUid) throw new HttpsError("permission-denied", "Layout request ownership changed.");
      const latestVersionId = typeof requestData.latestVersionId === "string" ? requestData.latestVersionId : "";
      if (latestVersionId && latestVersionId !== VERSION_ID) return {status: "ready" as const, versionId: latestVersionId};
      if (!versionSnap.exists) {
        transaction.create(versionRef, {
          title: VERSION_TITLE,
          notes: VERSION_NOTES,
          pdfPath,
          createdAt: admin.firestore.FieldValue.serverTimestamp(),
        });
      }
      transaction.update(ref, {
        status: "delivered",
        latestVersionId: VERSION_ID,
        autoGeneration: {status: "ready", version: VERSION_ID},
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      });
      return {status: "ready" as const, versionId: VERSION_ID};
    });
  } catch (error) {
    const requiresPlanningReview = error instanceof LayoutPlanFeasibilityError;
    await db.runTransaction(async (transaction) => {
      const current = await transaction.get(ref);
      if (!current.exists) return;
      const data = current.data() ?? {};
      if (data.ownerUid === initial.ownerUid && data.status === "in_design" && !data.latestVersionId) {
        transaction.update(ref, {
          status: requiresPlanningReview ? "under_review" : "submitted",
          autoGeneration: {
            status: requiresPlanningReview ? "needs_review" : "failed",
            version: VERSION_ID,
            ...(requiresPlanningReview ? {reason: "template_constraints"} : {}),
          },
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        });
      }
    });
    if (requiresPlanningReview) {
      throw new HttpsError("failed-precondition", error.message);
    }
    logger.error("Automatic homeowner layout generation failed", {
      planId,
      errorType: error instanceof Error ? error.name : typeof error,
    });
    throw new HttpsError("unavailable", "Your request was saved, but the concept could not be generated. Please retry.");
  }
}

/** Allows the owner to generate/recover a concept for a pending request. */
export const generateHomeownerLayoutConcept = onCall(
  {enforceAppCheck: true, timeoutSeconds: 120, memory: "256MiB", maxInstances: 10},
  async (request) => {
    const uid = request.auth?.uid;
    if (!uid || request.auth?.token.firebase?.sign_in_provider === "anonymous") {
      throw new HttpsError("unauthenticated", "Sign in to generate your layout concept.");
    }
    const planId = request.data?.requestId;
    if (typeof planId !== "string" || !/^[A-Za-z0-9_-]{1,150}$/.test(planId)) {
      throw new HttpsError("invalid-argument", "A valid layout request ID is required.");
    }
    return generateForRequest(planId, uid);
  },
);

/** Covers submissions from supported clients even if the app closes immediately. */
export const autoGenerateHomeownerLayoutOnSubmit = onDocumentCreated(
  {document: "layout_plan_requests/{planId}", retry: true, timeoutSeconds: 120, memory: "256MiB", maxInstances: 10},
  async (event) => {
    if (!event.data) return;
    try {
      await generateForRequest(event.params.planId);
    } catch (error) {
      // Invalid or unsupported briefs are permanent planning failures. Retrying
      // the same create event cannot make the geometry fit; retain review state.
      if (error instanceof HttpsError && error.code === "failed-precondition") {
        logger.warn("Layout request requires planning review", {planId: event.params.planId});
        return;
      }
      throw error;
    }
  },
);
