"use strict";
var __importDefault = (this && this.__importDefault) || function (mod) {
    return (mod && mod.__esModule) ? mod : { "default": mod };
};
Object.defineProperty(exports, "__esModule", { value: true });
exports.redis = exports.supabase = exports.startServer = void 0;
const express_1 = __importDefault(require("express"));
const helmet_1 = __importDefault(require("helmet"));
const cors_1 = __importDefault(require("cors"));
const dotenv_1 = __importDefault(require("dotenv"));
const supabase_js_1 = require("@supabase/supabase-js");
const redis_1 = require("./utils/redis");
const firebase_1 = require("./utils/firebase");
const logger_1 = require("./utils/logger");
const errorHandler_1 = require("./middleware/errorHandler");
const validation_1 = require("./middleware/validation");
const rateLimit_1 = require("./middleware/rateLimit");
const auth_1 = require("./middleware/auth");
const piiRedaction_1 = require("./middleware/piiRedaction");
const securityMonitor_1 = require("./middleware/securityMonitor");
const errors_1 = __importDefault(require("./routes/errors"));
const dashboard_1 = __importDefault(require("./routes/dashboard"));
const securityProgram_1 = __importDefault(require("./routes/securityProgram"));
const health_1 = __importDefault(require("./routes/health"));
// Load environment variables
dotenv_1.default.config();
const app = (0, express_1.default)();
const PORT = process.env.PORT || 8080;
const NODE_ENV = process.env.NODE_ENV || 'development';
// Initialize Firebase Admin
(0, firebase_1.ensureFirebaseInitialized)();
// Initialize Supabase
const supabaseUrl = process.env.SUPABASE_URL;
const supabaseKey = process.env.SUPABASE_KEY;
const supabase = supabaseUrl && supabaseKey
    ? (0, supabase_js_1.createClient)(supabaseUrl, supabaseKey)
    : null;
exports.supabase = supabase;
if (!supabase) {
    logger_1.logger.warn('SUPABASE_URL or SUPABASE_KEY not configured, Supabase functionality will be disabled');
}
// Initialize Redis
const redis = (0, redis_1.createRedisClient)();
exports.redis = redis;
// ============================================================================
// MIDDLEWARE
// ============================================================================
// Security middleware
app.use((0, helmet_1.default)());
app.use((0, cors_1.default)({
    origin: process.env.ALLOWED_ORIGINS?.split(',') || ['http://localhost:3000'],
    credentials: true,
}));
// Body parser
app.use(express_1.default.json({ limit: '1mb' }));
app.use(express_1.default.urlencoded({ limit: '1mb', extended: true }));
// Request logging
app.use((req, res, next) => {
    const start = Date.now();
    res.on('finish', () => {
        const duration = Date.now() - start;
        logger_1.logger.info({
            method: req.method,
            path: req.path,
            status: res.statusCode,
            duration: `${duration}ms`,
            ip: req.ip,
        });
    });
    next();
});
// Security monitoring (runs before rate limiting — always records events)
app.use(securityMonitor_1.securityMonitor);
// Rate limiting
app.use('/api/', rateLimit_1.rateLimiter);
// PII redaction — strips sensitive data before reaching route handlers
app.use('/api/v1/errors/', piiRedaction_1.piiRedaction);
// Request validation
app.use('/api/', validation_1.requestValidator);
// ============================================================================
// ROUTES
// ============================================================================
// Health check (no auth required)
app.use('/health', health_1.default);
// Authentication for protected API routes
app.use('/api/', auth_1.authMiddleware);
// Dashboard endpoints
app.use('/api/v1/dashboard', dashboard_1.default);
app.use('/api/v1/dashboard/security-program', securityProgram_1.default);
// Error logging endpoints
app.use('/api/v1/errors', errors_1.default);
// ============================================================================
// 404 HANDLER
// ============================================================================
app.use((req, res) => {
    res.status(404).json({
        error: 'Not Found',
        message: `Route ${req.method} ${req.path} does not exist`,
        timestamp: new Date().toISOString(),
    });
});
// ============================================================================
// ERROR HANDLER
// ============================================================================
app.use(errorHandler_1.errorHandler);
// ============================================================================
// GRACEFUL SHUTDOWN
// ============================================================================
let server = null;
const gracefulShutdown = async (signal) => {
    logger_1.logger.info(`Received ${signal}, starting graceful shutdown...`);
    if (server) {
        server.close(async () => {
            logger_1.logger.info('HTTP server closed');
            // Close database connections if Firebase was initialized
            try {
                const db = (0, firebase_1.getDb)();
                await db.terminate();
                logger_1.logger.info('Firestore connection closed');
            }
            catch (error) {
                logger_1.logger.warn('Firestore termination skipped or failed', error);
            }
            // Close Redis connection
            await redis.quit();
            logger_1.logger.info('Redis connection closed');
            // Exit process
            process.exit(0);
        });
    }
};
process.on('SIGTERM', () => gracefulShutdown('SIGTERM'));
process.on('SIGINT', () => gracefulShutdown('SIGINT'));
// ============================================================================
// SERVER START
// ============================================================================
const startServer = () => {
    return new Promise((resolve, reject) => {
        try {
            server = app.listen(PORT, () => {
                logger_1.logger.info({
                    message: 'Server started successfully',
                    port: PORT,
                    environment: NODE_ENV,
                    timestamp: new Date().toISOString(),
                });
                resolve();
            });
            server.on('error', (error) => {
                logger_1.logger.error('Server error:', error);
                reject(error);
            });
        }
        catch (error) {
            logger_1.logger.error('Failed to start server:', error);
            reject(error);
        }
    });
};
exports.startServer = startServer;
// Start server if this is main module
if (require.main === module) {
    (0, exports.startServer)().catch((error) => {
        logger_1.logger.error('Fatal error:', error);
        process.exit(1);
    });
}
// Export app for testing
exports.default = app;
//# sourceMappingURL=server.js.map