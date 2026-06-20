"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
const express_1 = require("express");
const errorHandler_1 = require("@middleware/errorHandler");
const logger_1 = require("@utils/logger");
const router = (0, express_1.Router)();
/**
 * GET /api/v1/dashboard/stats
 * Get dashboard statistics
 */
router.get('/stats', (0, errorHandler_1.asyncHandler)(async (req, res) => {
    const { period = '24h' } = req.query;
    logger_1.logger.info({
        message: 'Get dashboard stats',
        period,
        userId: req.user?.uid,
    });
    // TODO: Calculate stats from Supabase
    // - Total errors
    // - Crash rate
    // - Affected users
    // - Error trend
    res.status(200).json({
        period,
        stats: {
            totalErrors: 0,
            crashRate: 0,
            affectedUsers: 0,
            criticalCount: 0,
        },
        timestamp: new Date().toISOString(),
    });
}));
/**
 * GET /api/v1/dashboard/errors/trending
 * Get trending errors
 */
router.get('/errors/trending', (0, errorHandler_1.asyncHandler)(async (req, res) => {
    const { limit = '10' } = req.query;
    logger_1.logger.info({
        message: 'Get trending errors',
        limit,
        userId: req.user?.uid,
    });
    // TODO: Get top errors by count/severity
    // TODO: Include affected users count
    // TODO: Include trend direction
    res.status(200).json({
        data: [],
        limit: parseInt(limit),
    });
}));
/**
 * GET /api/v1/dashboard/errors/timeline
 * Get error timeline
 */
router.get('/errors/timeline', (0, errorHandler_1.asyncHandler)(async (req, res) => {
    const { period = '24h', granularity = '1h' } = req.query;
    logger_1.logger.info({
        message: 'Get error timeline',
        period,
        granularity,
        userId: req.user?.uid,
    });
    // TODO: Get errors over time from Supabase
    // TODO: Group by granularity (1h, 1d, etc)
    // TODO: Include breakdown by severity
    res.status(200).json({
        period,
        granularity,
        data: [],
        timestamp: new Date().toISOString(),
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
    // TODO: Get unique devices from Firestore
    // TODO: Include OS breakdown
    // TODO: Include app version breakdown
    // TODO: Include last seen info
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
    // TODO: Get alert rules from Firestore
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
    // TODO: Update alert in Firestore
    // TODO: Add to audit log
    res.status(200).json({
        success: true,
        message: 'Alert updated',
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
    // TODO: Check all services
    // - Firestore
    // - Supabase
    // - Redis
    // - Cloud Functions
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
exports.default = router;
//# sourceMappingURL=dashboard.js.map