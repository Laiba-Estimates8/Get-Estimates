"use strict";
var __createBinding = (this && this.__createBinding) || (Object.create ? (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    var desc = Object.getOwnPropertyDescriptor(m, k);
    if (!desc || ("get" in desc ? !m.__esModule : desc.writable || desc.configurable)) {
      desc = { enumerable: true, get: function() { return m[k]; } };
    }
    Object.defineProperty(o, k2, desc);
}) : (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    o[k2] = m[k];
}));
var __setModuleDefault = (this && this.__setModuleDefault) || (Object.create ? (function(o, v) {
    Object.defineProperty(o, "default", { enumerable: true, value: v });
}) : function(o, v) {
    o["default"] = v;
});
var __importStar = (this && this.__importStar) || (function () {
    var ownKeys = function(o) {
        ownKeys = Object.getOwnPropertyNames || function (o) {
            var ar = [];
            for (var k in o) if (Object.prototype.hasOwnProperty.call(o, k)) ar[ar.length] = k;
            return ar;
        };
        return ownKeys(o);
    };
    return function (mod) {
        if (mod && mod.__esModule) return mod;
        var result = {};
        if (mod != null) for (var k = ownKeys(mod), i = 0; i < k.length; i++) if (k[i] !== "default") __createBinding(result, mod, k[i]);
        __setModuleDefault(result, mod);
        return result;
    };
})();
Object.defineProperty(exports, "__esModule", { value: true });
const express_1 = require("express");
const admin = __importStar(require("firebase-admin"));
const errorHandler_1 = require("../middleware/errorHandler");
const validation_1 = require("../middleware/validation");
const validation_2 = require("../middleware/validation");
const firebase_1 = require("../utils/firebase");
const logger_1 = require("../utils/logger");
const redis_1 = require("../utils/redis");
const router = (0, express_1.Router)();
function normalizeTimestamp(value) {
    if (typeof value === 'number') {
        return new Date(value).toISOString();
    }
    if (typeof value === 'string') {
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
router.post('/report', (0, validation_1.validateBody)(validation_2.schemas.errorReport), (0, errorHandler_1.asyncHandler)(async (req, res) => {
    const { message, severity, errorType, stackTrace, userId, context, customData } = req.body;
    const deviceId = req.deviceId || 'unknown';
    try {
        const enrichedContext = {
            ...(context ?? {}),
            ...(req.headers['x-app-version'] ? { appVersion: req.headers['x-app-version'] } : {}),
            ...(req.headers['x-os-version'] ? { osVersion: req.headers['x-os-version'] } : {}),
        };
        const errorDoc = {
            message,
            severity,
            errorType,
            ...(stackTrace ? { stackTrace } : {}),
            ...(userId || req.user?.uid ? { userId: userId || req.user?.uid } : {}),
            deviceId,
            ...(Object.keys(enrichedContext).length > 0 ? { context: enrichedContext } : {}),
            ...(customData ? { customData } : {}),
            createdAt: admin.firestore.FieldValue.serverTimestamp(),
            synced: false,
            isDuplicate: false,
        };
        // Store in Firestore
        const docRef = await (0, firebase_1.getDb)().collection('errors').add(errorDoc);
        // Send alert email if critical
        if (severity === 'high' || severity === 'critical') {
            // Trigger email alert (via Cloud Function or background job)
            await (0, redis_1.getRedisClient)().lPush('email_alerts', JSON.stringify({
                type: 'error_alert',
                errorId: docRef.id,
                severity,
                message,
                timestamp: new Date().toISOString(),
            }));
        }
        // Cache in Redis for quick access
        await (0, redis_1.getRedisClient)().setEx(`error:${docRef.id}`, 3600, JSON.stringify(errorDoc));
        logger_1.logger.info('Error reported successfully', {
            errorId: docRef.id,
            severity,
            errorType,
            deviceId,
        });
        res.status(201).json({
            success: true,
            id: docRef.id,
            message: 'Error reported successfully',
            timestamp: new Date().toISOString(),
        });
    }
    catch (error) {
        logger_1.logger.error('Failed to report error', { error });
        throw error;
    }
}));
/**
 * PATCH /api/v1/errors/:id/resolve
 * Mark an error as resolved
 */
router.patch('/:id/resolve', (0, errorHandler_1.asyncHandler)(async (req, res) => {
    const { id } = req.params;
    try {
        const db = (0, firebase_1.getDb)();
        const docRef = db.collection('errors').doc(id);
        const doc = await docRef.get();
        if (!doc.exists) {
            return res.status(404).json({
                error: 'Error not found',
            });
        }
        const resolvedAt = new Date().toISOString();
        const updatedError = {
            ...doc.data(),
            resolvedAt,
            resolved: true,
            resolvedBy: req.user?.uid || 'monitoring-dashboard',
        };
        await docRef.update({
            resolvedAt,
            resolved: true,
            resolvedBy: req.user?.uid || 'monitoring-dashboard',
        });
        await (0, redis_1.getRedisClient)().setEx(`error:${id}`, 3600, JSON.stringify(updatedError));
        await db.collection('audit_logs').add({
            action: 'error_resolved',
            errorId: id,
            userId: req.user?.uid,
            deviceId: req.deviceId,
            timestamp: admin.firestore.FieldValue.serverTimestamp(),
        });
        logger_1.logger.info('Error resolved successfully', {
            errorId: id,
            userId: req.user?.uid,
        });
        res.status(200).json({
            success: true,
            message: 'Error resolved',
            resolvedAt,
        });
    }
    catch (error) {
        logger_1.logger.error('Failed to resolve error', { error });
        throw error;
    }
}));
/**
 * POST /api/v1/errors/report-batch
 * Submit multiple error reports
 */
router.post('/report-batch', (0, validation_1.validateBody)(validation_2.schemas.batchErrorReport), (0, errorHandler_1.asyncHandler)(async (req, res) => {
    const { errors } = req.body;
    const deviceId = req.deviceId || 'unknown';
    if (!Array.isArray(errors) || errors.length === 0) {
        return res.status(400).json({
            error: 'errors must be a non-empty array',
        });
    }
    if (errors.length > 50) {
        return res.status(400).json({
            error: 'Maximum 50 errors per batch',
        });
    }
    try {
        const db = (0, firebase_1.getDb)();
        const batch = db.batch();
        const docIds = [];
        let criticalCount = 0;
        for (const error of errors) {
            const docRef = db.collection('errors').doc();
            const normalizedTimestamp = normalizeTimestamp(error.timestamp);
            const errorDoc = {
                ...error,
                timestamp: normalizedTimestamp,
                deviceId,
                context: {
                    ...error.context,
                    appVersion: req.headers['x-app-version'],
                    osVersion: req.headers['x-os-version'],
                },
                createdAt: admin.firestore.FieldValue.serverTimestamp(),
                synced: false,
            };
            batch.set(docRef, errorDoc);
            docIds.push(docRef.id);
            if (error.severity === 'critical') {
                criticalCount++;
            }
        }
        // Commit batch
        await batch.commit();
        // Send alert if there are critical errors
        if (criticalCount > 0) {
            await (0, redis_1.getRedisClient)().lPush('email_alerts', JSON.stringify({
                type: 'batch_alert',
                count: errors.length,
                criticalCount,
                deviceId,
                timestamp: new Date().toISOString(),
            }));
        }
        logger_1.logger.info('Batch errors reported successfully', {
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
    }
    catch (error) {
        logger_1.logger.error('Failed to report batch errors', { error });
        throw error;
    }
}));
/**
 * GET /api/v1/errors
 * List errors
 */
router.get('/', (0, errorHandler_1.asyncHandler)(async (req, res) => {
    const limit = Math.min(parseInt(req.query.limit) || 50, 100);
    const offset = parseInt(req.query.offset) || 0;
    const { severity, errorType, userId } = req.query;
    try {
        let query = (0, firebase_1.getDb)().collection('errors');
        // Apply filters
        if (severity) {
            query = query.where('severity', '==', severity);
        }
        if (errorType) {
            query = query.where('errorType', '==', errorType);
        }
        if (userId) {
            query = query.where('userId', '==', userId);
        }
        // Get total count
        const countSnapshot = await query.count().get();
        const total = countSnapshot.data().count;
        // Get paginated results
        const snapshot = await query
            .orderBy('createdAt', 'desc')
            .limit(limit)
            .offset(offset)
            .get();
        const errors = snapshot.docs.map((doc) => ({
            id: doc.id,
            ...doc.data(),
        }));
        logger_1.logger.info('Errors listed', {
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
    }
    catch (error) {
        logger_1.logger.error('Failed to list errors', { error });
        throw error;
    }
}));
/**
 * GET /api/v1/errors/:id
 * Get error details
 */
router.get('/:id', (0, errorHandler_1.asyncHandler)(async (req, res) => {
    const { id } = req.params;
    try {
        // Try to get from cache first
        const cached = await (0, redis_1.getRedisClient)().get(`error:${id}`);
        if (cached) {
            return res.status(200).json({
                error: JSON.parse(cached),
                fromCache: true,
            });
        }
        // Get from Firestore
        const db = (0, firebase_1.getDb)();
        const doc = await db.collection('errors').doc(id).get();
        if (!doc.exists) {
            return res.status(404).json({
                error: 'Error not found',
            });
        }
        const errorData = doc.data();
        // Get related errors
        const relatedSnapshot = await db
            .collection('errors')
            .where('errorType', '==', errorData?.errorType)
            .orderBy('createdAt', 'desc')
            .limit(5)
            .get();
        const related = relatedSnapshot.docs.map((d) => ({
            id: d.id,
            ...d.data(),
        }));
        // Cache the result
        await (0, redis_1.getRedisClient)().setEx(`error:${id}`, 3600, JSON.stringify({ id, ...errorData }));
        logger_1.logger.info('Error details retrieved', { errorId: id });
        res.status(200).json({
            error: {
                id,
                ...errorData,
            },
            related,
        });
    }
    catch (error) {
        logger_1.logger.error('Failed to get error details', { error });
        throw error;
    }
}));
/**
 * DELETE /api/v1/errors/:id
 * Delete error
 */
router.delete('/:id', (0, errorHandler_1.asyncHandler)(async (req, res) => {
    const { id } = req.params;
    try {
        // Delete from Firestore
        const db = (0, firebase_1.getDb)();
        await db.collection('errors').doc(id).delete();
        // Remove from cache
        await (0, redis_1.getRedisClient)().del(`error:${id}`);
        // Log audit trail
        await db.collection('audit_logs').add({
            action: 'error_deleted',
            errorId: id,
            userId: req.user?.uid,
            deviceId: req.deviceId,
            timestamp: admin.firestore.FieldValue.serverTimestamp(),
        });
        logger_1.logger.info('Error deleted', {
            errorId: id,
            userId: req.user?.uid,
        });
        res.status(200).json({
            success: true,
            message: 'Error deleted',
        });
    }
    catch (error) {
        logger_1.logger.error('Failed to delete error', { error });
        throw error;
    }
}));
exports.default = router;
//# sourceMappingURL=errors.js.map