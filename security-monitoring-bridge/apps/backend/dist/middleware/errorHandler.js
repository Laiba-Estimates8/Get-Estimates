"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.throwError = exports.asyncHandler = exports.errorHandler = exports.AppError = void 0;
const logger_1 = require("../utils/logger");
// Custom error class
class AppError extends Error {
    constructor(statusCode, message, details) {
        super(message);
        this.statusCode = statusCode;
        this.message = message;
        this.details = details;
        Object.setPrototypeOf(this, AppError.prototype);
    }
}
exports.AppError = AppError;
/**
 * Global error handler middleware
 */
const errorHandler = (err, req, res, next) => {
    const isProduction = process.env.NODE_ENV === 'production';
    // Log error
    (0, logger_1.logError)(err, {
        method: req.method,
        path: req.path,
        userId: req.user?.uid,
        deviceId: req.deviceId,
        ip: req.ip,
    });
    // Default error response
    let statusCode = 500;
    let errorMessage = 'Internal Server Error';
    let errorDetails;
    // Handle AppError
    if (err instanceof AppError) {
        statusCode = err.statusCode;
        errorMessage = err.message;
        errorDetails = err.details;
    }
    // Handle specific error types
    else if (err instanceof SyntaxError) {
        statusCode = 400;
        errorMessage = 'Invalid JSON in request body';
    }
    // Handle MongoDB errors
    else if (err.name === 'MongoError') {
        statusCode = 400;
        errorMessage = 'Database error';
    }
    // Handle Firestore errors
    else if (err.message?.includes('Firestore')) {
        statusCode = 503;
        errorMessage = 'Database service unavailable';
    }
    // Handle generic errors
    else if (err instanceof Error) {
        // In development, include error message
        if (!isProduction) {
            errorMessage = err.message;
        }
    }
    // Response
    const errorResponse = {
        error: 'Internal Server Error',
        message: errorMessage,
        ...(errorDetails && { details: errorDetails }),
        ...(process.env.NODE_ENV === 'development' && {
            stack: err.stack,
            type: err.name,
        }),
        timestamp: new Date().toISOString(),
    };
    // Send response
    res.status(statusCode).json(errorResponse);
};
exports.errorHandler = errorHandler;
/**
 * Async error wrapper
 * Wraps async route handlers to catch errors
 */
const asyncHandler = (fn) => {
    return (req, res, next) => {
        Promise.resolve(fn(req, res, next)).catch(next);
    };
};
exports.asyncHandler = asyncHandler;
/**
 * Throw AppError
 */
const throwError = (statusCode, message, details) => {
    throw new AppError(statusCode, message, details);
};
exports.throwError = throwError;
//# sourceMappingURL=errorHandler.js.map