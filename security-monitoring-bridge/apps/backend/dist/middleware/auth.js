"use strict";
var __importDefault = (this && this.__importDefault) || function (mod) {
    return (mod && mod.__esModule) ? mod : { "default": mod };
};
Object.defineProperty(exports, "__esModule", { value: true });
exports.requireRole = exports.optionalAuth = exports.authMiddleware = void 0;
const node_crypto_1 = __importDefault(require("node:crypto"));
const firebase_1 = require("../utils/firebase");
const logger_1 = require("../utils/logger");
const DEFAULT_MONITORING_SDK_API_KEY = 'monitoring-sdk-default-key-change-in-production';
const DEFAULT_MONITORING_DASHBOARD_API_KEY = 'monitoring-dashboard-default-key-change-in-production';
function getMonitoringSdkApiKey() {
    return process.env.MONITORING_SDK_API_KEY || DEFAULT_MONITORING_SDK_API_KEY;
}
function getMonitoringDashboardApiKey() {
    return process.env.MONITORING_DASHBOARD_API_KEY || DEFAULT_MONITORING_DASHBOARD_API_KEY;
}
function getRequestPath(req) {
    return req.originalUrl.split('?')[0] || req.originalUrl;
}
function isDashboardRoute(req) {
    const path = getRequestPath(req);
    return path.startsWith('/api/v1/dashboard');
}
function isMonitoringSdkRoute(req) {
    const path = getRequestPath(req);
    return path === '/api/v1/errors/report' || path === '/api/v1/errors/report-batch';
}
function safeTokenEquals(left, right) {
    const leftBuffer = Buffer.from(left, 'utf8');
    const rightBuffer = Buffer.from(right, 'utf8');
    if (leftBuffer.length !== rightBuffer.length) {
        return false;
    }
    return node_crypto_1.default.timingSafeEqual(leftBuffer, rightBuffer);
}
function verifyMonitoringSdkSignature(req, apiKey) {
    const signature = req.headers['x-signature'];
    const timestamp = req.headers['x-timestamp'];
    const deviceId = req.headers['x-device-id'];
    if (typeof signature !== 'string' ||
        typeof timestamp !== 'string' ||
        typeof deviceId !== 'string') {
        return false;
    }
    const body = JSON.stringify(req.body ?? {});
    const message = `${getRequestPath(req)}|${req.method}|${body}|${timestamp}|${deviceId}`;
    const expectedSignature = node_crypto_1.default
        .createHmac('sha256', apiKey)
        .update(message)
        .digest('hex');
    return node_crypto_1.default.timingSafeEqual(Buffer.from(signature, 'utf8'), Buffer.from(expectedSignature, 'utf8'));
}
/**
 * Firebase Auth middleware
 * Verifies Firebase ID token in Authorization header
 */
const authMiddleware = async (req, res, next) => {
    try {
        const authHeader = req.headers.authorization;
        if (!authHeader || !authHeader.startsWith('Bearer ')) {
            res.status(401).json({
                error: 'Unauthorized',
                message: 'Missing or invalid Authorization header',
            });
            return;
        }
        const token = authHeader.substring(7);
        const sdkApiKey = getMonitoringSdkApiKey();
        const dashboardApiKey = getMonitoringDashboardApiKey();
        try {
            if (isDashboardRoute(req) && safeTokenEquals(token, dashboardApiKey)) {
                req.user = {
                    uid: 'monitoring-dashboard',
                    appId: 'monitoring-dashboard',
                };
                next();
                return;
            }
            if (isMonitoringSdkRoute(req) && token === sdkApiKey) {
                req.user = {
                    uid: 'monitoring-sdk',
                    appId: 'monitoring-sdk',
                    deviceId: req.headers['x-device-id'],
                };
                req.deviceId = req.headers['x-device-id'];
                req.appVersion = req.headers['x-app-version'];
                req.osVersion = req.headers['x-os-version'];
                req.timestamp = parseInt(req.headers['x-timestamp']) || Date.now();
                req.signature = req.headers['x-signature'];
                const now = Date.now();
                const timeDiff = Math.abs(now - req.timestamp);
                const maxTimeDiff = 5 * 60 * 1000;
                if (timeDiff > maxTimeDiff) {
                    res.status(401).json({
                        error: 'Unauthorized',
                        message: 'Request timestamp too old',
                    });
                    return;
                }
                if (!verifyMonitoringSdkSignature(req, sdkApiKey)) {
                    res.status(401).json({
                        error: 'Unauthorized',
                        message: 'Invalid request signature',
                    });
                    return;
                }
                next();
                return;
            }
            const decodedToken = await (0, firebase_1.getFirebaseAuth)().verifyIdToken(token);
            // Attach user info to request
            req.user = {
                uid: decodedToken.uid,
                email: decodedToken.email,
                appId: decodedToken.firebase?.sign_in_provider,
            };
            // Extract device info from headers
            req.deviceId = req.headers['x-device-id'];
            req.appVersion = req.headers['x-app-version'];
            req.osVersion = req.headers['x-os-version'];
            req.timestamp = parseInt(req.headers['x-timestamp']) || Date.now();
            req.signature = req.headers['x-signature'];
            // Validate timestamp (must be within 5 minutes)
            const now = Date.now();
            const timeDiff = Math.abs(now - req.timestamp);
            const maxTimeDiff = 5 * 60 * 1000; // 5 minutes
            if (timeDiff > maxTimeDiff) {
                res.status(401).json({
                    error: 'Unauthorized',
                    message: 'Request timestamp too old',
                });
                return;
            }
            next();
        }
        catch (tokenError) {
            (0, logger_1.logError)(tokenError, { context: 'Token verification failed' });
            res.status(401).json({
                error: 'Unauthorized',
                message: 'Invalid token',
            });
            return;
        }
    }
    catch (error) {
        (0, logger_1.logError)(error, { context: 'Auth middleware error' });
        res.status(500).json({
            error: 'Internal Server Error',
            message: 'Authentication error',
        });
        return;
    }
};
exports.authMiddleware = authMiddleware;
/**
 * Optional auth - doesn't fail if token is invalid
 * Used for endpoints that can work with or without auth
 */
const optionalAuth = async (req, res, next) => {
    try {
        const authHeader = req.headers.authorization;
        if (authHeader && authHeader.startsWith('Bearer ')) {
            const token = authHeader.substring(7);
            try {
                const decodedToken = await (0, firebase_1.getFirebaseAuth)().verifyIdToken(token);
                req.user = {
                    uid: decodedToken.uid,
                    email: decodedToken.email,
                };
            }
            catch {
                // Token invalid, but continue anyway
                logger_1.logger.debug('Optional auth: invalid token, continuing without auth');
            }
        }
        next();
    }
    catch (error) {
        (0, logger_1.logError)(error, { context: 'Optional auth error' });
        // Continue regardless of error
        next();
    }
};
exports.optionalAuth = optionalAuth;
/**
 * Check if user has specific role
 */
const requireRole = (allowedRoles) => {
    return (req, res, next) => {
        if (!req.user) {
            return res.status(401).json({
                error: 'Unauthorized',
                message: 'Authentication required',
            });
        }
        // TODO: Implement role checking
        // This would typically check Firestore for user roles
        // For now, allow all authenticated users
        next();
    };
};
exports.requireRole = requireRole;
//# sourceMappingURL=auth.js.map