"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.strictRateLimiter = exports.rateLimiter = void 0;
const redis_1 = require("../utils/redis");
const logger_1 = require("../utils/logger");
// Rate limit configuration (tuned for production — tightened Phase 2)
const LIMITS = {
    // Per IP address: 300 req/min (was 1000 — too permissive for a monitoring API)
    global: {
        windowSeconds: 60,
        maxRequests: 300,
    },
    // Per device: 60 req/min (was 500 — one device shouldn't flood errors)
    device: {
        windowSeconds: 60,
        maxRequests: 60,
    },
    // Per endpoint: tighter limits on error ingestion paths
    endpoints: {
        '/api/v1/errors/report': {
            windowSeconds: 60,
            maxRequests: 30, // was 100 — single error/2s per device
        },
        '/api/v1/errors/report-batch': {
            windowSeconds: 60,
            maxRequests: 10, // batch uploads should be infrequent
        },
    },
};
/**
 * Rate limiting middleware
 */
const rateLimiter = async (req, res, next) => {
    try {
        const ip = req.ip || 'unknown';
        const deviceId = req.headers['x-device-id'];
        const endpoint = req.path;
        // Check global rate limit (per IP)
        const ipLimit = LIMITS.global;
        const ipResult = await (0, redis_1.incrementRateLimit)(`ratelimit:ip:${ip}`, ipLimit.maxRequests, ipLimit.windowSeconds);
        if (ipResult.count > ipLimit.maxRequests) {
            logger_1.logger.warn({
                message: 'Rate limit exceeded (IP)',
                ip,
                count: ipResult.count,
                limit: ipLimit.maxRequests,
            });
            return res.status(429).json({
                error: 'Too Many Requests',
                message: 'Rate limit exceeded',
                retryAfter: Math.ceil((ipResult.resetAt - Date.now()) / 1000),
            });
        }
        // Check device rate limit
        if (deviceId) {
            const deviceLimit = LIMITS.device;
            const deviceResult = await (0, redis_1.incrementRateLimit)(`ratelimit:device:${deviceId}`, deviceLimit.maxRequests, deviceLimit.windowSeconds);
            if (deviceResult.count > deviceLimit.maxRequests) {
                logger_1.logger.warn({
                    message: 'Rate limit exceeded (device)',
                    deviceId,
                    count: deviceResult.count,
                    limit: deviceLimit.maxRequests,
                });
                return res.status(429).json({
                    error: 'Too Many Requests',
                    message: 'Rate limit exceeded',
                    retryAfter: Math.ceil((deviceResult.resetAt - Date.now()) / 1000),
                });
            }
        }
        // Check endpoint-specific rate limit
        const endpointLimit = LIMITS.endpoints[endpoint];
        if (endpointLimit) {
            const endpointKey = deviceId
                ? `ratelimit:endpoint:${endpoint}:${deviceId}`
                : `ratelimit:endpoint:${endpoint}:${ip}`;
            const endpointResult = await (0, redis_1.incrementRateLimit)(endpointKey, endpointLimit.maxRequests, endpointLimit.windowSeconds);
            if (endpointResult.count > endpointLimit.maxRequests) {
                logger_1.logger.warn({
                    message: 'Rate limit exceeded (endpoint)',
                    endpoint,
                    deviceId,
                    ip,
                    count: endpointResult.count,
                    limit: endpointLimit.maxRequests,
                });
                return res.status(429).json({
                    error: 'Too Many Requests',
                    message: 'Rate limit exceeded for this endpoint',
                    retryAfter: Math.ceil((endpointResult.resetAt - Date.now()) / 1000),
                });
            }
        }
        // Add rate limit info to response headers
        res.set({
            'X-RateLimit-Limit': String(ipLimit.maxRequests),
            'X-RateLimit-Remaining': String(ipResult.remaining),
            'X-RateLimit-Reset': String(Math.ceil(ipResult.resetAt / 1000)),
        });
        next();
    }
    catch (error) {
        logger_1.logger.error({
            message: 'Rate limiter error',
            error: error instanceof Error ? error.message : String(error),
        });
        // Fail open - allow request if rate limiting fails
        next();
    }
};
exports.rateLimiter = rateLimiter;
/**
 * Stricter rate limiter for sensitive endpoints
 */
const strictRateLimiter = async (req, res, next) => {
    try {
        const deviceId = req.headers['x-device-id'];
        const ip = req.ip || 'unknown';
        // Use device ID if available, otherwise IP
        const identifier = deviceId || ip;
        // 10 requests per minute per device/IP
        const result = await (0, redis_1.incrementRateLimit)(`ratelimit:strict:${identifier}`, 10, 60);
        if (result.count > 10) {
            return res.status(429).json({
                error: 'Too Many Requests',
                message: 'Too many requests for this sensitive operation',
                retryAfter: Math.ceil((result.resetAt - Date.now()) / 1000),
            });
        }
        res.set({
            'X-RateLimit-Limit': '10',
            'X-RateLimit-Remaining': String(result.remaining),
            'X-RateLimit-Reset': String(Math.ceil(result.resetAt / 1000)),
        });
        next();
    }
    catch (error) {
        logger_1.logger.error({
            message: 'Strict rate limiter error',
            error: error instanceof Error ? error.message : String(error),
        });
        // Fail open
        next();
    }
};
exports.strictRateLimiter = strictRateLimiter;
//# sourceMappingURL=rateLimit.js.map