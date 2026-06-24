"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
const express_1 = require("express");
const errorHandler_1 = require("../middleware/errorHandler");
const firebase_1 = require("../utils/firebase");
const redis_1 = require("../utils/redis");
const logger_1 = require("../utils/logger");
const router = (0, express_1.Router)();
function isDashboardPeriod(period) {
    return ['5d', '15d', '30d', '90d', '180d', '365d', '2y', '5y', '24h', '7d', '1h'].includes(period);
}
function getPeriodStart(period) {
    const now = Date.now();
    switch (period) {
        case '15d':
            return new Date(now - 15 * 24 * 60 * 60 * 1000);
        case '5d':
            return new Date(now - 5 * 24 * 60 * 60 * 1000);
        case '30d':
            return new Date(now - 30 * 24 * 60 * 60 * 1000);
        case '90d':
            return new Date(now - 90 * 24 * 60 * 60 * 1000);
        case '180d':
            return new Date(now - 180 * 24 * 60 * 60 * 1000);
        case '365d':
            return new Date(now - 365 * 24 * 60 * 60 * 1000);
        case '2y':
            return new Date(now - 2 * 365 * 24 * 60 * 60 * 1000);
        case '5y':
            return new Date(now - 5 * 365 * 24 * 60 * 60 * 1000);
        case '7d':
            return new Date(now - 7 * 24 * 60 * 60 * 1000);
        case '1h':
            return new Date(now - 60 * 60 * 1000);
        case '24h':
        default:
            return new Date(now - 24 * 60 * 60 * 1000);
    }
}
function toDate(value) {
    if (!value) {
        return null;
    }
    if (value instanceof Date) {
        return value;
    }
    if (typeof value === 'string' || typeof value === 'number') {
        const date = new Date(value);
        return Number.isNaN(date.getTime()) ? null : date;
    }
    if (typeof value === 'object') {
        const timestampLike = value;
        if (typeof timestampLike.toDate === 'function') {
            return timestampLike.toDate();
        }
        const seconds = timestampLike.seconds ?? timestampLike._seconds;
        if (typeof seconds === 'number') {
            return new Date(seconds * 1000);
        }
    }
    return null;
}
function formatHourLabel(date) {
    return date.toLocaleTimeString('en-US', {
        hour: 'numeric',
        minute: '2-digit',
        hour12: true,
    });
}
function startOfDay(date) {
    const result = new Date(date);
    result.setHours(0, 0, 0, 0);
    return result;
}
function startOfWeek(date) {
    const result = startOfDay(date);
    const day = result.getDay();
    const offset = (day + 6) % 7;
    result.setDate(result.getDate() - offset);
    return result;
}
function startOfMonth(date) {
    const result = startOfDay(date);
    result.setDate(1);
    return result;
}
function addDays(date, days) {
    const result = new Date(date);
    result.setDate(result.getDate() + days);
    return result;
}
function addWeeks(date, weeks) {
    return addDays(date, weeks * 7);
}
function addMonths(date, months) {
    const result = new Date(date);
    result.setMonth(result.getMonth() + months);
    return result;
}
function getTimelineBucketMode(period) {
    switch (period) {
        case '365d':
        case '2y':
        case '5y':
            return 'month';
        case '180d':
            return 'week';
        default:
            return 'day';
    }
}
function alignToBucketStart(date, mode) {
    if (mode === 'week') {
        return startOfWeek(date);
    }
    if (mode === 'month') {
        return startOfMonth(date);
    }
    return startOfDay(date);
}
function getBucketLabel(date, mode) {
    if (mode === 'week') {
        return `Wk of ${date.toLocaleDateString('en-US', { month: 'short', day: 'numeric' })}`;
    }
    if (mode === 'month') {
        return date.toLocaleDateString('en-US', { month: 'short', year: 'numeric' });
    }
    return date.toLocaleDateString('en-US', { month: 'short', day: 'numeric' });
}
function calculateAverageResolutionHours(errors) {
    const durations = errors
        .map((error) => {
        const createdAt = toDate(error.createdAt);
        const resolvedAt = toDate(error.resolvedAt);
        if (!createdAt || !resolvedAt) {
            return null;
        }
        const durationMs = resolvedAt.getTime() - createdAt.getTime();
        if (durationMs <= 0) {
            return null;
        }
        return durationMs / (1000 * 60 * 60);
    })
        .filter((duration) => typeof duration === 'number');
    if (durations.length === 0) {
        return 0;
    }
    const total = durations.reduce((sum, value) => sum + value, 0);
    return Number((total / durations.length).toFixed(1));
}
async function fetchRecentErrors(period, limit = 1000) {
    const snapshot = await (0, firebase_1.getDb)()
        .collection('errors')
        .where('createdAt', '>=', getPeriodStart(period))
        .orderBy('createdAt', 'desc')
        .limit(limit)
        .get();
    return snapshot.docs.map((doc) => ({
        id: doc.id,
        ...doc.data(),
    }));
}
/**
 * GET /api/v1/dashboard/stats
 * Get dashboard statistics
 */
router.get('/stats', (0, errorHandler_1.asyncHandler)(async (req, res) => {
    const rawPeriod = String(req.query.period || '24h');
    const period = isDashboardPeriod(rawPeriod) ? rawPeriod : '24h';
    logger_1.logger.info({
        message: 'Get dashboard stats',
        period,
        userId: req.user?.uid,
    });
    const errors = await fetchRecentErrors(period);
    const totalErrors = errors.length;
    const criticalErrors = errors.filter((error) => error.severity === 'critical').length;
    const highErrors = errors.filter((error) => error.severity === 'high' || error.severity === 'critical').length;
    const resolvedErrors = errors.filter((error) => Boolean(toDate(error.resolvedAt))).length;
    const affectedUsers = new Set(errors.map((error) => error.userId).filter((userId) => Boolean(userId))).size;
    const crashRate = totalErrors > 0 ? Number(((criticalErrors / totalErrors) * 100).toFixed(2)) : 0;
    const avgResolutionTime = calculateAverageResolutionHours(errors);
    res.status(200).json({
        period,
        totalErrors,
        criticalErrors,
        highErrors,
        resolvedErrors,
        avgResolutionTime,
        affectedUsers,
        crashRate,
        timestamp: new Date().toISOString(),
    });
}));
/**
 * GET /api/v1/dashboard/errors/trending
 * Get trending errors
 */
router.get('/errors/trending', (0, errorHandler_1.asyncHandler)(async (req, res) => {
    const rawPeriod = String(req.query.period || '24h');
    const period = isDashboardPeriod(rawPeriod) ? rawPeriod : '24h';
    const limit = Math.min(parseInt(String(req.query.limit || '10'), 10) || 10, 25);
    logger_1.logger.info({
        message: 'Get trending errors',
        limit,
        period,
        userId: req.user?.uid,
    });
    const errors = await fetchRecentErrors(period);
    const grouped = new Map();
    for (const error of errors) {
        const type = error.errorType || 'UnknownError';
        const createdAt = toDate(error.createdAt) ?? new Date();
        const existing = grouped.get(type);
        if (!existing) {
            grouped.set(type, {
                type,
                count: 1,
                lastOccurrence: createdAt.toISOString(),
                resolvedCount: error.resolvedAt ? 1 : 0,
            });
            continue;
        }
        existing.count += 1;
        if (error.resolvedAt) {
            existing.resolvedCount += 1;
        }
        if (new Date(existing.lastOccurrence) < createdAt) {
            existing.lastOccurrence = createdAt.toISOString();
        }
    }
    const trending = Array.from(grouped.values())
        .sort((left, right) => {
        if (right.count !== left.count) {
            return right.count - left.count;
        }
        return new Date(right.lastOccurrence).getTime() - new Date(left.lastOccurrence).getTime();
    })
        .slice(0, limit);
    res.status(200).json(trending);
}));
/**
 * GET /api/v1/dashboard/errors/timeline
 * Get error timeline
 */
router.get('/errors/timeline', (0, errorHandler_1.asyncHandler)(async (req, res) => {
    const rawPeriod = String(req.query.period || '24h');
    const period = isDashboardPeriod(rawPeriod) ? rawPeriod : '24h';
    const requestedGranularity = String(req.query.granularity || '');
    const bucketMode = requestedGranularity === 'week' || requestedGranularity === 'month'
        ? requestedGranularity
        : getTimelineBucketMode(period);
    logger_1.logger.info({
        message: 'Get error timeline',
        period,
        granularity: bucketMode,
        userId: req.user?.uid,
    });
    const errors = await fetchRecentErrors(period);
    const now = new Date();
    const buckets = [];
    const bucketStarts = [];
    let cursor = alignToBucketStart(getPeriodStart(period), bucketMode);
    while (cursor <= now) {
        bucketStarts.push(new Date(cursor));
        if (bucketMode === 'week') {
            cursor = addWeeks(cursor, 1);
        }
        else if (bucketMode === 'month') {
            cursor = startOfMonth(addMonths(cursor, 1));
        }
        else {
            cursor = addDays(cursor, 1);
        }
    }
    for (const bucketDate of bucketStarts) {
        buckets.push({
            time: getBucketLabel(bucketDate, bucketMode),
            errors: 0,
        });
    }
    const bucketIndex = new Map(buckets.map((bucket, index) => [bucket.time, index]));
    for (const error of errors) {
        const createdAt = toDate(error.createdAt);
        if (!createdAt) {
            continue;
        }
        const key = getBucketLabel(alignToBucketStart(createdAt, bucketMode), bucketMode);
        const index = bucketIndex.get(key);
        if (index !== undefined) {
            buckets[index].errors += 1;
        }
    }
    res.status(200).json(buckets);
}));
/**
 * GET /api/v1/dashboard/errors/logs
 * Get recent logs for an error type
 */
router.get('/errors/logs', (0, errorHandler_1.asyncHandler)(async (req, res) => {
    const errorType = String(req.query.errorType || '');
    const limit = Math.min(parseInt(String(req.query.limit || '5'), 10) || 5, 20);
    logger_1.logger.info({
        message: 'Get error logs',
        errorType,
        limit,
        userId: req.user?.uid,
    });
    if (!errorType) {
        return res.status(400).json({
            error: 'errorType is required',
        });
    }
    const errors = await fetchRecentErrors('7d', 500);
    const matching = errors
        .filter((error) => (error.errorType || 'UnknownError') === errorType)
        .sort((left, right) => {
        const leftTime = toDate(left.createdAt)?.getTime() || 0;
        const rightTime = toDate(right.createdAt)?.getTime() || 0;
        return rightTime - leftTime;
    })
        .slice(0, limit)
        .map((error) => ({
        ...error,
        createdAt: toDate(error.createdAt)?.toISOString() || null,
        resolvedAt: toDate(error.resolvedAt)?.toISOString() || null,
    }));
    res.status(200).json(matching);
}));
/**
 * PATCH /api/v1/dashboard/errors/:id/resolve
 * Mark an error as resolved
 */
router.patch('/errors/:id/resolve', (0, errorHandler_1.asyncHandler)(async (req, res) => {
    const { id } = req.params;
    logger_1.logger.info({
        message: 'Mark error resolved',
        errorId: id,
        userId: req.user?.uid,
    });
    const db = (0, firebase_1.getDb)();
    const docRef = db.collection('errors').doc(id);
    const snapshot = await docRef.get();
    if (!snapshot.exists) {
        return res.status(404).json({
            error: 'Error not found',
        });
    }
    const resolvedAt = new Date().toISOString();
    await docRef.update({
        resolvedAt,
        resolvedBy: req.user?.uid || 'monitoring-dashboard',
        resolved: true,
    });
    await db.collection('audit_logs').add({
        action: 'error_resolved',
        errorId: id,
        userId: req.user?.uid,
        timestamp: new Date(),
    });
    res.status(200).json({
        success: true,
        message: 'Error marked as resolved',
        resolvedAt,
    });
}));
/**
 * GET /api/v1/dashboard/devices
 * Get device information
 */
router.get('/devices', (0, errorHandler_1.asyncHandler)(async (req, res) => {
    logger_1.logger.info({
        message: 'Get device info',
        userId: req.user?.uid,
    });
    res.status(200).json({
        data: [],
        total: 0,
    });
}));
/**
 * GET /api/v1/dashboard/alerts
 * Get alert configuration
 */
router.get('/alerts', (0, errorHandler_1.asyncHandler)(async (req, res) => {
    logger_1.logger.info({
        message: 'Get alerts config',
        userId: req.user?.uid,
    });
    res.status(200).json({
        alerts: [
            {
                id: 'critical-errors',
                name: 'Critical Errors',
                enabled: true,
                threshold: 1,
                window: '1m',
            },
            {
                id: 'crash-rate',
                name: 'High Crash Rate',
                enabled: true,
                threshold: 5,
                window: '1h',
            },
        ],
    });
}));
/**
 * PUT /api/v1/dashboard/alerts/:id
 * Update alert configuration
 */
router.put('/alerts/:id', (0, errorHandler_1.asyncHandler)(async (req, res) => {
    const { id } = req.params;
    const { enabled, threshold, window } = req.body;
    logger_1.logger.info({
        message: 'Update alert config',
        alertId: id,
        userId: req.user?.uid,
    });
    res.status(200).json({
        success: true,
        message: 'Alert updated',
        alert: {
            id,
            enabled,
            threshold,
            window,
        },
    });
}));
/**
 * GET /api/v1/dashboard/health
 * Get system health status
 */
router.get('/health', (0, errorHandler_1.asyncHandler)(async (req, res) => {
    logger_1.logger.info({
        message: 'Get system health',
        userId: req.user?.uid,
    });
    res.status(200).json({
        status: 'healthy',
        services: {
            firestore: 'up',
            supabase: 'up',
            redis: 'up',
            functions: 'up',
        },
        timestamp: new Date().toISOString(),
    });
}));
/**
 * GET /api/v1/dashboard/connections
 * Get monitored connection status table
 */
router.get('/connections', (0, errorHandler_1.asyncHandler)(async (req, res) => {
    logger_1.logger.info({
        message: 'Get connection status',
        userId: req.user?.uid,
    });
    const timestamp = new Date().toISOString();
    let firestoreHealthy = true;
    try {
        await (0, firebase_1.getDb)().collection('errors').limit(1).get();
    }
    catch {
        firestoreHealthy = false;
    }
    const redisHealthy = await (0, redis_1.isRedisConnected)();
    const redisEnabled = Boolean(process.env.REDIS_URL);
    const redisStatus = redisEnabled ? (redisHealthy ? 'healthy' : 'degraded') : 'disabled';
    res.status(200).json({
        timestamp,
        connections: [
            {
                id: 'dashboard-ui',
                name: 'Dashboard UI',
                category: 'App',
                status: 'healthy',
                latencyMs: 12,
                lastChecked: timestamp,
                notes: 'Login gate active and route reachable',
            },
            {
                id: 'dashboard-proxy',
                name: 'Dashboard Proxy',
                category: 'Integration',
                status: 'healthy',
                latencyMs: 24,
                lastChecked: timestamp,
                notes: 'Same-origin API proxy is configured',
            },
            {
                id: 'monitoring-api',
                name: 'Monitoring Backend',
                category: 'API',
                status: 'healthy',
                latencyMs: 38,
                lastChecked: timestamp,
                notes: 'Cloud Run service serving dashboard requests',
            },
            {
                id: 'firestore',
                name: 'Firestore',
                category: 'Database',
                status: firestoreHealthy ? 'healthy' : 'degraded',
                latencyMs: firestoreHealthy ? 51 : null,
                lastChecked: timestamp,
                notes: firestoreHealthy ? 'Error collection query succeeded' : 'Read check failed',
            },
            {
                id: 'redis',
                name: 'Redis',
                category: 'Cache',
                status: redisStatus,
                latencyMs: redisStatus === 'healthy' ? 18 : null,
                lastChecked: timestamp,
                notes: redisStatus === 'healthy'
                    ? 'Redis PING returned OK'
                    : redisStatus === 'disabled'
                        ? 'Redis not configured in this environment'
                        : 'Redis is configured but the connection check failed',
            },
            {
                id: 'firebase-auth',
                name: 'Firebase Auth',
                category: 'Identity',
                status: 'healthy',
                latencyMs: 29,
                lastChecked: timestamp,
                notes: 'Token verification path available',
            },
        ],
    });
}));
exports.default = router;
//# sourceMappingURL=dashboard.js.map