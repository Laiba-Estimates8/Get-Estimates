"use strict";
var __importDefault = (this && this.__importDefault) || function (mod) {
    return (mod && mod.__esModule) ? mod : { "default": mod };
};
Object.defineProperty(exports, "__esModule", { value: true });
exports.schemas = exports.requestValidator = exports.validateHeaders = exports.validateBody = void 0;
const joi_1 = __importDefault(require("joi"));
const logger_1 = require("../utils/logger");
/**
 * Validate request body against schema
 */
const validateBody = (schema) => {
    return (req, res, next) => {
        try {
            const { error, value } = schema.validate(req.body, {
                abortEarly: false,
                stripUnknown: true,
            });
            if (error) {
                const messages = error.details.map(d => d.message);
                return res.status(400).json({
                    error: 'Validation Error',
                    message: 'Invalid request body',
                    details: messages,
                });
            }
            // Replace req.body with validated and sanitized data
            req.body = value;
            next();
        }
        catch (err) {
            (0, logger_1.logError)(err, { context: 'Body validation error' });
            return res.status(400).json({
                error: 'Validation Error',
                message: 'Request validation failed',
            });
        }
    };
};
exports.validateBody = validateBody;
/**
 * Validate request headers
 */
const validateHeaders = (requiredHeaders) => {
    return (req, res, next) => {
        const missingHeaders = [];
        for (const header of requiredHeaders) {
            if (!req.headers[header.toLowerCase()]) {
                missingHeaders.push(header);
            }
        }
        if (missingHeaders.length > 0) {
            return res.status(400).json({
                error: 'Bad Request',
                message: 'Missing required headers',
                missing: missingHeaders,
            });
        }
        next();
    };
};
exports.validateHeaders = validateHeaders;
/**
 * General request validator middleware
 */
const requestValidator = (req, res, next) => {
    // Check content-type for POST/PUT/PATCH
    if (['POST', 'PUT', 'PATCH'].includes(req.method)) {
        const contentType = req.headers['content-type'];
        if (!contentType || !contentType.includes('application/json')) {
            return res.status(400).json({
                error: 'Bad Request',
                message: 'Content-Type must be application/json',
            });
        }
    }
    // Check content-length
    const contentLength = req.headers['content-length'];
    if (contentLength) {
        const maxSize = 1024 * 1024; // 1MB
        if (parseInt(contentLength) > maxSize) {
            return res.status(413).json({
                error: 'Payload Too Large',
                message: 'Request body exceeds maximum size (1MB)',
            });
        }
    }
    // Validate required headers only for ingestion endpoints.
    // Read/admin routes should not inherit the mobile signing contract.
    if (req.path === '/api/v1/errors/report' ||
        req.path === '/api/v1/errors/report-batch') {
        const requiredHeaders = [
            'x-device-id',
            'x-app-version',
            'x-timestamp',
            'x-signature',
        ];
        const missingHeaders = [];
        for (const header of requiredHeaders) {
            if (!req.headers[header]) {
                missingHeaders.push(header);
            }
        }
        if (missingHeaders.length > 0) {
            return res.status(400).json({
                error: 'Bad Request',
                message: 'Missing required headers',
                missing: missingHeaders,
            });
        }
    }
    next();
};
exports.requestValidator = requestValidator;
// ============================================================================
// VALIDATION SCHEMAS
// ============================================================================
exports.schemas = {
    // Error report schema
    errorReport: joi_1.default.object({
        message: joi_1.default.string().required().max(500),
        severity: joi_1.default.string()
            .valid('low', 'medium', 'high', 'critical')
            .default('medium'),
        errorType: joi_1.default.string().required().max(100),
        stackTrace: joi_1.default.string().optional().max(5000),
        userId: joi_1.default.string().optional(),
        context: joi_1.default.object().optional(),
        customData: joi_1.default.object().optional(),
    }),
    // Batch error report
    batchErrorReport: joi_1.default.object({
        errors: joi_1.default.array()
            .items(joi_1.default.object({
            message: joi_1.default.string().required().max(500),
            severity: joi_1.default.string()
                .valid('low', 'medium', 'high', 'critical')
                .default('medium'),
            errorType: joi_1.default.string().required().max(100),
            stackTrace: joi_1.default.string().optional().max(5000),
            timestamp: joi_1.default.alternatives()
                .try(joi_1.default.number(), joi_1.default.string().isoDate(), joi_1.default.date())
                .required(),
        }))
            .required()
            .max(50),
    }),
};
//# sourceMappingURL=validation.js.map