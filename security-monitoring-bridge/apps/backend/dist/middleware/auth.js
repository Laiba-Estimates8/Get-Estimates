"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.requireRole = exports.optionalAuth = exports.authMiddleware = void 0;
const auth_1 = require("firebase-admin/auth");
const logger_1 = require("@utils/logger");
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
        try {
            const decodedToken = await (0, auth_1.getAuth)().verifyIdToken(token);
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
                const decodedToken = await (0, auth_1.getAuth)().verifyIdToken(token);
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