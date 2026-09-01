import { Request, Response, NextFunction } from "express";
import {
  MAX_BATCH_BYTES,
  MAX_EVENT_BYTES,
  sanitizeBatchPayload,
  sanitizeMonitoringEvent,
} from "../utils/monitoringSanitizer";

function isBatchPayload(body: unknown): boolean {
  return Boolean(
    body &&
    typeof body === "object" &&
    Array.isArray((body as { errors?: unknown[] }).errors),
  );
}

/**
 * Monitoring ingest sanitizer.
 * Runs after auth so request signature validation still uses the raw client body.
 */
export const piiRedaction = (
  req: Request,
  res: Response,
  next: NextFunction,
) => {
  try {
    if (!req.body || typeof req.body !== "object") {
      return next();
    }

    if (isBatchPayload(req.body)) {
      const { sanitized, byteSize } = sanitizeBatchPayload(req.body);
      if (byteSize > MAX_BATCH_BYTES) {
        return res.status(413).json({
          error: "Payload Too Large",
          message: `Sanitized batch payload exceeds maximum size (${MAX_BATCH_BYTES} bytes)`,
        });
      }
      req.body = sanitized;
      return next();
    }

    const { sanitized, byteSize } = sanitizeMonitoringEvent(req.body);
    if (byteSize > MAX_EVENT_BYTES) {
      return res.status(413).json({
        error: "Payload Too Large",
        message: `Sanitized event exceeds maximum size (${MAX_EVENT_BYTES} bytes)`,
      });
    }

    req.body = sanitized;
    return next();
  } catch (error) {
    return res.status(413).json({
      error: "Payload Too Large",
      message:
        error instanceof Error
          ? error.message
          : "Monitoring payload could not be sanitized safely",
    });
  }
};
