"use strict";
var __importDefault = (this && this.__importDefault) || function (mod) {
    return (mod && mod.__esModule) ? mod : { "default": mod };
};
Object.defineProperty(exports, "__esModule", { value: true });
exports.logRequest = exports.logDebug = exports.logWarn = exports.logInfo = exports.logError = exports.logger = void 0;
const winston_1 = __importDefault(require("winston"));
const logLevel = process.env.LOG_LEVEL || 'info';
const nodeEnv = process.env.NODE_ENV || 'development';
// Define log format
const logFormat = winston_1.default.format.combine(winston_1.default.format.timestamp({ format: 'YYYY-MM-DD HH:mm:ss' }), winston_1.default.format.errors({ stack: true }), winston_1.default.format.printf(({ level, message, timestamp, ...meta }) => {
    // If message is an object, stringify it
    const msg = typeof message === 'object' ? JSON.stringify(message) : message;
    const metaStr = Object.keys(meta).length ? JSON.stringify(meta, null, 2) : '';
    return `[${timestamp}] ${level.toUpperCase()}: ${msg} ${metaStr}`;
}));
// Create logger instance
exports.logger = winston_1.default.createLogger({
    level: logLevel,
    format: logFormat,
    defaultMeta: { service: 'monitoring-backend' },
    transports: [
        // Console output
        new winston_1.default.transports.Console({
            format: winston_1.default.format.combine(winston_1.default.format.colorize(), logFormat),
        }),
        // File: All logs
        new winston_1.default.transports.File({
            filename: 'logs/all.log',
            maxsize: 10485760, // 10MB
            maxFiles: 5,
        }),
        // File: Error logs only
        new winston_1.default.transports.File({
            filename: 'logs/error.log',
            level: 'error',
            maxsize: 10485760,
            maxFiles: 5,
        }),
    ],
});
// Helper functions for structured logging
const logError = (error, context) => {
    const errorData = error instanceof Error ? {
        message: error.message,
        stack: error.stack,
        name: error.name,
    } : { error };
    exports.logger.error({
        ...errorData,
        ...(context && { context }),
    });
};
exports.logError = logError;
const logInfo = (message, data) => {
    exports.logger.info({
        message,
        ...(data && { data }),
    });
};
exports.logInfo = logInfo;
const logWarn = (message, data) => {
    exports.logger.warn({
        message,
        ...(data && { data }),
    });
};
exports.logWarn = logWarn;
const logDebug = (message, data) => {
    exports.logger.debug({
        message,
        ...(data && { data }),
    });
};
exports.logDebug = logDebug;
// Log request/response details
const logRequest = (method, path, statusCode, duration, userId, deviceId) => {
    exports.logger.info({
        message: 'HTTP Request',
        method,
        path,
        statusCode,
        duration,
        userId,
        deviceId,
    });
};
exports.logRequest = logRequest;
//# sourceMappingURL=logger.js.map