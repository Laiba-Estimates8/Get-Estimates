"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
const express_1 = require("express");
const firestore_1 = require("firebase-admin/firestore");
const redis_1 = require("../utils/redis");
const logger_1 = require("../utils/logger");
const router = (0, express_1.Router)();
/**
 * GET /health
 * Health check endpoint
 */
router.get('/', async (req, res) => {
    try {
        const checks = {
            status: 'ok',
            timestamp: new Date().toISOString(),
            uptime: process.uptime(),
            services: {
                firestore: false,
                redis: false,
            },
        };
        // Check Firestore
        try {
            const db = (0, firestore_1.getFirestore)();
            const doc = await db.collection('_health').doc('check').get();
            checks.services.firestore = true;
        }
        catch (error) {
            logger_1.logger.warn('Firestore health check failed', error);
            checks.services.firestore = false;
        }
        // Check Redis
        try {
            checks.services.redis = await (0, redis_1.isRedisConnected)();
        }
        catch (error) {
            logger_1.logger.warn('Redis health check failed', error);
            checks.services.redis = false;
        }
        // If critical services are down, return 503
        const criticalServicesDown = !checks.services.firestore;
        const statusCode = criticalServicesDown ? 503 : 200;
        res.status(statusCode).json(checks);
    }
    catch (error) {
        logger_1.logger.error('Health check failed:', error);
        res.status(503).json({
            status: 'error',
            message: 'Health check failed',
            timestamp: new Date().toISOString(),
        });
    }
});
/**
 * GET /health/ready
 * Readiness probe for Kubernetes
 */
router.get('/ready', async (req, res) => {
    try {
        // Check if all services are ready
        const db = (0, firestore_1.getFirestore)();
        await db.collection('_health').doc('ready').get();
        res.status(200).json({ status: 'ready' });
    }
    catch (error) {
        res.status(503).json({ status: 'not-ready' });
    }
});
/**
 * GET /health/live
 * Liveness probe for Kubernetes
 */
router.get('/live', (req, res) => {
    res.status(200).json({ status: 'alive' });
});
exports.default = router;
//# sourceMappingURL=health.js.map