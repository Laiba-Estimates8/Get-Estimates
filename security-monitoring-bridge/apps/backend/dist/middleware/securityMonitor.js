"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.securityMonitor = void 0;
const logger_1 = require("../utils/logger");
const redis_1 = require("../utils/redis");
async function recordSecurityEvent(event) {
    logger_1.logger.warn('SECURITY_EVENT', event);
    try {
        const redis = (0, redis_1.getRedisClient)();
        await redis.lPush('security_events', JSON.stringify(event));
        // Keep only last 1000 security events
        await redis.lTrim('security_events', 0, 999);
    }
    catch {
        // Redis unavailable — log only, don't block the request
    }
}
// Track requests per IP in-memory (fallback when Redis unavailable)
const ipRequestCounts = new Map();
function checkInMemoryRateLimit(ip, maxReqs, windowMs) {
    const now = Date.now();
    const entry = ipRequestCounts.get(ip);
    if (!entry || now - entry.windowStart > windowMs) {
        ipRequestCounts.set(ip, { count: 1, windowStart: now });
        return false; // not exceeded
    }
    entry.count++;
    return entry.count > maxReqs;
}
const BLOCKED_USER_AGENTS = [
    'sqlmap', 'nikto', 'nmap', 'masscan', 'zgrab',
    'dirbuster', 'gobuster', 'wfuzz', 'hydra', 'medusa',
    'burp', 'zap', 'acunetix', 'nessus',
];
const SUSPICIOUS_PATHS = [
    '/wp-admin', '/wp-login', '/.env', '/admin', '/phpmyadmin',
    '/.git', '/etc/passwd', '/proc/', '/api/../',
    'union+select', 'script>', '<script', 'eval(',
];
/**
 * Security monitoring middleware — detects and logs suspicious activity.
 * Does NOT block requests (rate limiter handles that); only records events.
 */
const securityMonitor = async (req, _res, next) => {
    const ip = req.ip || req.socket.remoteAddress || 'unknown';
    const ua = (req.headers['user-agent'] || '').toLowerCase();
    const path = req.originalUrl.toLowerCase();
    // 1. Detect known scanner user agents
    if (BLOCKED_USER_AGENTS.some((scanner) => ua.includes(scanner))) {
        await recordSecurityEvent({
            type: 'SCANNER_DETECTED',
            severity: 'high',
            ip,
            path: req.originalUrl,
            detail: `Known scanner user-agent: ${req.headers['user-agent']}`,
            timestamp: new Date().toISOString(),
        });
    }
    // 2. Detect path traversal and injection attempts
    if (SUSPICIOUS_PATHS.some((p) => path.includes(p))) {
        await recordSecurityEvent({
            type: 'SUSPICIOUS_PATH',
            severity: 'high',
            ip,
            path: req.originalUrl,
            detail: 'Path contains suspicious pattern',
            timestamp: new Date().toISOString(),
        });
    }
    // 3. Detect unusually large payloads (potential DoS)
    const contentLength = parseInt(req.headers['content-length'] || '0');
    if (contentLength > 900000) { // > 900KB (limit is 1MB)
        await recordSecurityEvent({
            type: 'LARGE_PAYLOAD',
            severity: 'medium',
            ip,
            path: req.originalUrl,
            detail: `Content-Length: ${contentLength} bytes`,
            timestamp: new Date().toISOString(),
        });
    }
    // 4. Rapid in-memory abuse detection (100 req/10s per IP)
    if (checkInMemoryRateLimit(ip, 100, 10000)) {
        await recordSecurityEvent({
            type: 'RAPID_REQUEST',
            severity: 'critical',
            ip,
            path: req.originalUrl,
            detail: 'Exceeded 100 requests in 10 seconds',
            timestamp: new Date().toISOString(),
        });
    }
    // 5. Missing or suspicious Authorization header on protected routes
    if (req.path.startsWith('/api/') && !req.path.startsWith('/api/v1/dashboard')) {
        const auth = req.headers.authorization || '';
        if (auth && !auth.startsWith('Bearer ')) {
            await recordSecurityEvent({
                type: 'INVALID_AUTH_FORMAT',
                severity: 'medium',
                ip,
                path: req.originalUrl,
                detail: 'Non-Bearer Authorization header',
                timestamp: new Date().toISOString(),
            });
        }
    }
    next();
};
exports.securityMonitor = securityMonitor;
//# sourceMappingURL=securityMonitor.js.map