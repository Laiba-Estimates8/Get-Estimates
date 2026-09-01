import { Router, Request, Response } from "express";
import { FieldValue, Query } from "firebase-admin/firestore";
import { asyncHandler } from "../middleware/errorHandler";
import { validateBody } from "../middleware/validation";
import { schemas } from "../middleware/validation";
import { getDb } from "../utils/firebase";
import { logger } from "../utils/logger";
import { getRedisClient } from "../utils/redis";
import {
  anonymizeIdentifier,
  sanitizeForLog,
  sanitizeMonitoringEvent,
} from "../utils/monitoringSanitizer";

const router = Router();

function normalizeTimestamp(value: unknown): string {
  if (typeof value === "number") {
    return new Date(value).toISOString();
  }

  if (typeof value === "string") {
    const parsed = new Date(value);
    if (!Number.isNaN(parsed.getTime())) {
      return parsed.toISOString();
    }
  }

  if (value instanceof Date) {
    return value.toISOString();
  }

  return new Date().toISOString();
}

/**
 * POST /api/v1/errors/report
 * Submit error report from client
 */
router.post(
  "/report",
  validateBody(schemas.errorReport),
  asyncHandler(async (req: Request, res: Response) => {
    const {
      message,
      severity,
      errorType,
      stackTrace,
      userId,
      context,
      customData,
    } = req.body;
    const deviceId = req.deviceId
      ? anonymizeIdentifier(req.deviceId)
      : "unknown";

    try {
      const enrichedContext = {
        ...(context ?? {}),
        ...(req.headers["x-app-version"]
          ? { appVersion: req.headers["x-app-version"] }
          : {}),
        ...(req.headers["x-os-version"]
          ? { osVersion: req.headers["x-os-version"] }
          : {}),
      };

      const sanitizedEvent = sanitizeMonitoringEvent({
        message,
        severity,
        errorType,
        ...(stackTrace ? { stackTrace } : {}),
        ...(userId || req.user?.uid ? { userId: userId || req.user?.uid } : {}),
        deviceId,
        ...(Object.keys(enrichedContext).length > 0
          ? { context: enrichedContext }
          : {}),
        ...(customData ? { customData } : {}),
      }).sanitized;

      const errorDoc = {
        ...sanitizedEvent,
        createdAt: FieldValue.serverTimestamp(),
        synced: false,
        isDuplicate: false,
      };

      // Store in Firestore
      const docRef = await getDb().collection("errors").add(errorDoc);

      // Send alert email if critical
      if (severity === "high" || severity === "critical") {
        // Trigger email alert (via Cloud Function or background job)
        await getRedisClient().lPush(
          "email_alerts",
          JSON.stringify({
            type: "error_alert",
            errorId: docRef.id,
            severity,
            message: sanitizedEvent.message,
            timestamp: new Date().toISOString(),
          }),
        );
      }

      // Cache in Redis for quick access
      await getRedisClient().setEx(
        `error:${docRef.id}`,
        3600,
        JSON.stringify(errorDoc),
      );

      logger.info("Error reported successfully", {
        errorId: docRef.id,
        severity,
        errorType,
        deviceId,
      });

      res.status(201).json({
        success: true,
        id: docRef.id,
        message: "Error reported successfully",
        timestamp: new Date().toISOString(),
      });
    } catch (error) {
      logger.error("Failed to report error", { error });
      throw error;
    }
  }),
);

/**
 * PATCH /api/v1/errors/:id/resolve
 * Mark an error as resolved
 */
router.patch(
  "/:id/resolve",
  asyncHandler(async (req: Request, res: Response) => {
    const id = String(req.params.id);

    try {
      const db = getDb();
      const docRef = db.collection("errors").doc(id);
      const doc = await docRef.get();

      if (!doc.exists) {
        return res.status(404).json({
          error: "Error not found",
        });
      }

      const resolvedAt = new Date().toISOString();
      const updatedError = {
        ...doc.data(),
        resolvedAt,
        resolved: true,
        resolvedBy: req.user?.uid || "monitoring-dashboard",
      };

      await docRef.update({
        resolvedAt,
        resolved: true,
        resolvedBy: req.user?.uid || "monitoring-dashboard",
      });

      await getRedisClient().setEx(
        `error:${id}`,
        3600,
        JSON.stringify(updatedError),
      );

      await db.collection("audit_logs").add({
        action: "error_resolved",
        errorId: id,
        userId: req.user?.uid,
        deviceId: req.deviceId ? anonymizeIdentifier(req.deviceId) : undefined,
        timestamp: FieldValue.serverTimestamp(),
      });

      logger.info("Error resolved successfully", {
        errorId: id,
        userId: req.user?.uid,
      });

      res.status(200).json({
        success: true,
        message: "Error resolved",
        resolvedAt,
      });
    } catch (error) {
      logger.error("Failed to resolve error", { error });
      throw error;
    }
  }),
);

/**
 * POST /api/v1/errors/report-batch
 * Submit multiple error reports
 */
router.post(
  "/report-batch",
  validateBody(schemas.batchErrorReport),
  asyncHandler(async (req: Request, res: Response) => {
    const { errors } = req.body;
    const deviceId = req.deviceId
      ? anonymizeIdentifier(req.deviceId)
      : "unknown";

    if (!Array.isArray(errors) || errors.length === 0) {
      return res.status(400).json({
        error: "errors must be a non-empty array",
      });
    }

    if (errors.length > 50) {
      return res.status(400).json({
        error: "Maximum 50 errors per batch",
      });
    }

    try {
      const db = getDb();
      const batch = db.batch();
      const docIds: string[] = [];
      let criticalCount = 0;

      for (const error of errors) {
        const docRef = db.collection("errors").doc();
        const normalizedTimestamp = normalizeTimestamp(error.timestamp);
        const sanitizedEvent = sanitizeMonitoringEvent({
          ...error,
          timestamp: normalizedTimestamp,
          deviceId,
          context: {
            ...error.context,
            appVersion: req.headers["x-app-version"],
            osVersion: req.headers["x-os-version"],
          },
        }).sanitized;

        const errorDoc = {
          ...sanitizedEvent,
          createdAt: FieldValue.serverTimestamp(),
          synced: false,
        };

        batch.set(docRef, errorDoc);
        docIds.push(docRef.id);

        if (error.severity === "critical") {
          criticalCount++;
        }
      }

      // Commit batch
      await batch.commit();

      // Send alert if there are critical errors
      if (criticalCount > 0) {
        await getRedisClient().lPush(
          "email_alerts",
          JSON.stringify({
            type: "batch_alert",
            count: errors.length,
            criticalCount,
            deviceId,
            timestamp: new Date().toISOString(),
          }),
        );
      }

      logger.info("Batch errors reported successfully", {
        count: errors.length,
        criticalCount,
        deviceId,
      });

      res.status(201).json({
        success: true,
        count: errors.length,
        ids: docIds,
        timestamp: new Date().toISOString(),
      });
    } catch (error) {
      logger.error("Failed to report batch errors", { error });
      throw error;
    }
  }),
);

/**
 * GET /api/v1/errors
 * List errors
 */
router.get(
  "/",
  asyncHandler(async (req: Request, res: Response) => {
    const limit = Math.min(parseInt(req.query.limit as string) || 50, 100);
    const offset = parseInt(req.query.offset as string) || 0;
    const { severity, errorType, userId } = req.query;

    try {
      let query: Query = getDb().collection("errors");

      // Apply filters
      if (severity) {
        query = query.where("severity", "==", severity as string);
      }
      if (errorType) {
        query = query.where("errorType", "==", errorType as string);
      }
      if (userId) {
        query = query.where("userId", "==", userId as string);
      }

      // Get total count
      const countSnapshot = await query.count().get();
      const total = countSnapshot.data().count;

      // Get paginated results
      const snapshot = await query
        .orderBy("createdAt", "desc")
        .limit(limit)
        .offset(offset)
        .get();

      const errors = snapshot.docs.map((doc) => ({
        id: doc.id,
        ...sanitizeForLog(doc.data()),
      }));

      logger.info("Errors listed", {
        count: errors.length,
        total,
        offset,
      });

      res.status(200).json({
        data: errors,
        total,
        limit,
        offset,
        hasMore: offset + limit < total,
      });
    } catch (error) {
      logger.error("Failed to list errors", { error });
      throw error;
    }
  }),
);

/**
 * GET /api/v1/errors/:id
 * Get error details
 */
router.get(
  "/:id",
  asyncHandler(async (req: Request, res: Response) => {
    const id = String(req.params.id);

    try {
      // Try to get from cache first
      const cached = await getRedisClient().get(`error:${id}`);
      if (cached) {
        return res.status(200).json({
          error: sanitizeForLog(JSON.parse(cached)),
          fromCache: true,
        });
      }

      // Get from Firestore
      const db = getDb();
      const doc = await db.collection("errors").doc(id).get();

      if (!doc.exists) {
        return res.status(404).json({
          error: "Error not found",
        });
      }

      const errorData = doc.data();

      // Get related errors
      const relatedSnapshot = await db
        .collection("errors")
        .where("errorType", "==", errorData?.errorType)
        .orderBy("createdAt", "desc")
        .limit(5)
        .get();

      const related = relatedSnapshot.docs.map((d) => ({
        id: d.id,
        ...sanitizeForLog(d.data()),
      }));

      // Cache the result
      await getRedisClient().setEx(
        `error:${id}`,
        3600,
        JSON.stringify(sanitizeForLog({ id, ...errorData })),
      );

      logger.info("Error details retrieved", { errorId: id });

      res.status(200).json({
        error: {
          id,
          ...sanitizeForLog(errorData),
        },
        related,
      });
    } catch (error) {
      logger.error("Failed to get error details", { error });
      throw error;
    }
  }),
);

/**
 * DELETE /api/v1/errors/:id
 * Delete error
 */
router.delete(
  "/:id",
  asyncHandler(async (req: Request, res: Response) => {
    const id = String(req.params.id);

    try {
      // Delete from Firestore
      const db = getDb();
      await db.collection("errors").doc(id).delete();

      // Remove from cache
      await getRedisClient().del(`error:${id}`);

      // Log audit trail
      await db.collection("audit_logs").add({
        action: "error_deleted",
        errorId: id,
        userId: req.user?.uid,
        deviceId: req.deviceId ? anonymizeIdentifier(req.deviceId) : undefined,
        timestamp: FieldValue.serverTimestamp(),
      });

      logger.info("Error deleted", {
        errorId: id,
        userId: req.user?.uid,
      });

      res.status(200).json({
        success: true,
        message: "Error deleted",
      });
    } catch (error) {
      logger.error("Failed to delete error", { error });
      throw error;
    }
  }),
);

export default router;
