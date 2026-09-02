import { Request, Response, NextFunction } from "express";
import Joi from "joi";
import { logError } from "../utils/logger";

/**
 * Validate request body against schema
 */
export const validateBody = (schema: Joi.ObjectSchema) => {
  return (req: Request, res: Response, next: NextFunction) => {
    try {
      const { error, value } = schema.validate(req.body, {
        abortEarly: false,
        stripUnknown: true,
      });

      if (error) {
        const messages = error.details.map((d) => d.message);
        return res.status(400).json({
          error: "Validation Error",
          message: "Invalid request body",
          details: messages,
        });
      }

      // Replace req.body with validated and sanitized data
      req.body = value;
      next();
    } catch (err) {
      logError(err, { context: "Body validation error" });
      return res.status(400).json({
        error: "Validation Error",
        message: "Request validation failed",
      });
    }
  };
};

/**
 * Validate request headers
 */
export const validateHeaders = (requiredHeaders: string[]) => {
  return (req: Request, res: Response, next: NextFunction) => {
    const missingHeaders: string[] = [];

    for (const header of requiredHeaders) {
      if (!req.headers[header.toLowerCase()]) {
        missingHeaders.push(header);
      }
    }

    if (missingHeaders.length > 0) {
      return res.status(400).json({
        error: "Bad Request",
        message: "Missing required headers",
        missing: missingHeaders,
      });
    }

    next();
  };
};

/**
 * General request validator middleware
 */
export const requestValidator = (
  req: Request,
  res: Response,
  next: NextFunction,
) => {
  // Check content-type for POST/PUT/PATCH
  if (["POST", "PUT", "PATCH"].includes(req.method)) {
    const contentType = req.headers["content-type"];

    if (!contentType || !contentType.includes("application/json")) {
      return res.status(400).json({
        error: "Bad Request",
        message: "Content-Type must be application/json",
      });
    }
  }

  // Check content-length
  const contentLength = req.headers["content-length"];
  if (contentLength) {
    const maxSize = 1024 * 1024; // 1MB
    if (parseInt(contentLength) > maxSize) {
      return res.status(413).json({
        error: "Payload Too Large",
        message: "Request body exceeds maximum size (1MB)",
      });
    }
  }

  // Validate required headers only for ingestion endpoints.
  // Read/admin routes should not inherit the mobile signing contract.
  const requestPath = req.originalUrl.split("?")[0] || req.path;
  if (
    requestPath === "/api/v1/errors/report" ||
    requestPath === "/api/v1/errors/report-batch"
  ) {
    const requiredHeaders = [
      "x-device-id",
      "x-app-version",
      "x-timestamp",
      "x-signature",
    ];

    const missingHeaders: string[] = [];
    for (const header of requiredHeaders) {
      if (!req.headers[header]) {
        missingHeaders.push(header);
      }
    }

    if (missingHeaders.length > 0) {
      return res.status(400).json({
        error: "Bad Request",
        message: "Missing required headers",
        missing: missingHeaders,
      });
    }
  }

  next();
};

// ============================================================================
// VALIDATION SCHEMAS
// ============================================================================

export const schemas = {
  // Error report schema
  errorReport: Joi.object({
    message: Joi.string().required().max(500),
    severity: Joi.string()
      .valid("low", "medium", "high", "critical")
      .default("medium"),
    errorType: Joi.string().required().max(100),
    stackTrace: Joi.string().optional().max(5000),
    userId: Joi.string().optional(),
    context: Joi.object().optional(),
    customData: Joi.object().optional(),
    metadata: Joi.object().optional(),
    breadcrumbs: Joi.array().items(Joi.object().unknown(true)).optional(),
    headers: Joi.object().optional(),
    requestPayload: Joi.object().optional(),
    responsePayload: Joi.object().optional(),
  }),

  // Batch error report
  batchErrorReport: Joi.object({
    errors: Joi.array()
      .items(
        Joi.object({
          message: Joi.string().required().max(500),
          severity: Joi.string()
            .valid("low", "medium", "high", "critical")
            .default("medium"),
          errorType: Joi.string().required().max(100),
          stackTrace: Joi.string().optional().max(5000),
          userId: Joi.string().optional(),
          context: Joi.object().optional(),
          customData: Joi.object().optional(),
          metadata: Joi.object().optional(),
          breadcrumbs: Joi.array().items(Joi.object().unknown(true)).optional(),
          headers: Joi.object().optional(),
          requestPayload: Joi.object().optional(),
          responsePayload: Joi.object().optional(),
          timestamp: Joi.alternatives()
            .try(Joi.number(), Joi.string().isoDate(), Joi.date())
            .required(),
        }),
      )
      .required()
      .max(50),
  }),
};
