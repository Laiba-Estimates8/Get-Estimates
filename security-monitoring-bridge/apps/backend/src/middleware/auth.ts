import { Request, Response, NextFunction } from "express";
import crypto from "node:crypto";
import { getFirebaseAuth } from "../utils/firebase";
import { logError } from "../utils/logger";

// Extend Express Request type
declare global {
  namespace Express {
    interface Request {
      user?: {
        uid: string;
        email?: string;
        appId?: string;
        deviceId?: string;
      };
      appVersion?: string;
      osVersion?: string;
      deviceId?: string;
      timestamp?: number;
      signature?: string;
    }
  }
}

const DEFAULT_MONITORING_SDK_API_KEY =
  "monitoring-sdk-default-key-change-in-production";
const DEFAULT_MONITORING_DASHBOARD_API_KEY =
  "monitoring-dashboard-default-key-change-in-production";

function getRequiredSecret(name: string): string {
  const configured = process.env[name]?.trim();
  if (!configured) {
    throw new Error(`${name} must be configured securely`);
  }
  return configured;
}

function getMonitoringSdkApiKey(): string {
  const configured = getRequiredSecret("MONITORING_SDK_API_KEY");
  if (!configured || configured === DEFAULT_MONITORING_SDK_API_KEY) {
    throw new Error("MONITORING_SDK_API_KEY must be configured securely");
  }
  return configured;
}

function getValidMonitoringSdkApiKey(token: string): string | null {
  const current = getMonitoringSdkApiKey();
  if (safeTokenEquals(token, current)) {
    return current;
  }

  const previous = process.env.MONITORING_SDK_API_KEY_PREVIOUS?.trim();
  if (previous && safeTokenEquals(token, previous)) {
    return previous;
  }

  return null;
}

function getMonitoringDashboardApiKey(): string {
  const configured = getRequiredSecret("MONITORING_DASHBOARD_API_KEY");
  if (!configured || configured === DEFAULT_MONITORING_DASHBOARD_API_KEY) {
    throw new Error("MONITORING_DASHBOARD_API_KEY must be configured securely");
  }
  return configured;
}

function isValidDashboardToken(token: string): boolean {
  const current = getMonitoringDashboardApiKey();
  const previous = process.env.MONITORING_DASHBOARD_API_KEY_PREVIOUS?.trim();
  return (
    safeTokenEquals(token, current) ||
    Boolean(previous && safeTokenEquals(token, previous))
  );
}

function getRequestPath(req: Request): string {
  return req.originalUrl.split("?")[0] || req.originalUrl;
}

function isDashboardRoute(req: Request): boolean {
  const path = getRequestPath(req);
  return path.startsWith("/api/v1/dashboard");
}

function isMonitoringSdkRoute(req: Request): boolean {
  const path = getRequestPath(req);
  return (
    path === "/api/v1/errors/report" || path === "/api/v1/errors/report-batch"
  );
}

function safeTokenEquals(left: string, right: string): boolean {
  const leftBuffer = Buffer.from(left, "utf8");
  const rightBuffer = Buffer.from(right, "utf8");

  if (leftBuffer.length !== rightBuffer.length) {
    return false;
  }

  return crypto.timingSafeEqual(leftBuffer, rightBuffer);
}

function verifyMonitoringSdkSignature(req: Request, apiKey: string): boolean {
  const signature = req.headers["x-signature"];
  const timestamp = req.headers["x-timestamp"];
  const deviceId = req.headers["x-device-id"];

  if (
    typeof signature !== "string" ||
    typeof timestamp !== "string" ||
    typeof deviceId !== "string"
  ) {
    return false;
  }

  const body = JSON.stringify(req.body ?? {});
  const message = `${getRequestPath(req)}|${req.method}|${body}|${timestamp}|${deviceId}`;
  const expectedSignature = crypto
    .createHmac("sha256", apiKey)
    .update(message)
    .digest("hex");
  const signatureBuffer = Buffer.from(signature, "utf8");
  const expectedSignatureBuffer = Buffer.from(expectedSignature, "utf8");

  if (signatureBuffer.length !== expectedSignatureBuffer.length) {
    return false;
  }

  return crypto.timingSafeEqual(signatureBuffer, expectedSignatureBuffer);
}

/**
 * Firebase Auth middleware
 * Verifies Firebase ID token in Authorization header
 */
export const authMiddleware = async (
  req: Request,
  res: Response,
  next: NextFunction,
): Promise<void> => {
  try {
    const authHeader = req.headers.authorization;

    if (!authHeader || !authHeader.startsWith("Bearer ")) {
      res.status(401).json({
        error: "Unauthorized",
        message: "Missing or invalid Authorization header",
      });
      return;
    }

    const token = authHeader.substring(7);

    try {
      if (isDashboardRoute(req)) {
        if (!isValidDashboardToken(token)) {
          res.status(401).json({
            error: "Unauthorized",
            message: "Invalid token",
          });
          return;
        }

        req.user = {
          uid: "monitoring-dashboard",
          appId: "monitoring-dashboard",
        };

        next();
        return;
      }

      if (isMonitoringSdkRoute(req)) {
        const sdkApiKey = getValidMonitoringSdkApiKey(token);

        if (!sdkApiKey) {
          res.status(401).json({
            error: "Unauthorized",
            message: "Invalid token",
          });
          return;
        }

        req.user = {
          uid: "monitoring-sdk",
          appId: "monitoring-sdk",
          deviceId: req.headers["x-device-id"] as string | undefined,
        };

        req.deviceId = req.headers["x-device-id"] as string;
        req.appVersion = req.headers["x-app-version"] as string;
        req.osVersion = req.headers["x-os-version"] as string;
        req.timestamp =
          parseInt(req.headers["x-timestamp"] as string) || Date.now();
        req.signature = req.headers["x-signature"] as string;

        const now = Date.now();
        const timeDiff = Math.abs(now - req.timestamp);
        const maxTimeDiff = 5 * 60 * 1000;

        if (timeDiff > maxTimeDiff) {
          res.status(401).json({
            error: "Unauthorized",
            message: "Request timestamp too old",
          });
          return;
        }

        if (!verifyMonitoringSdkSignature(req, sdkApiKey)) {
          res.status(401).json({
            error: "Unauthorized",
            message: "Invalid request signature",
          });
          return;
        }

        next();
        return;
      }

      const decodedToken = await getFirebaseAuth().verifyIdToken(token);

      // Attach user info to request
      req.user = {
        uid: decodedToken.uid,
        email: decodedToken.email,
        appId: decodedToken.firebase?.sign_in_provider,
      };

      // Extract device info from headers
      req.deviceId = req.headers["x-device-id"] as string;
      req.appVersion = req.headers["x-app-version"] as string;
      req.osVersion = req.headers["x-os-version"] as string;
      req.timestamp =
        parseInt(req.headers["x-timestamp"] as string) || Date.now();
      req.signature = req.headers["x-signature"] as string;

      // Validate timestamp (must be within 5 minutes)
      const now = Date.now();
      const timeDiff = Math.abs(now - req.timestamp);
      const maxTimeDiff = 5 * 60 * 1000; // 5 minutes

      if (timeDiff > maxTimeDiff) {
        res.status(401).json({
          error: "Unauthorized",
          message: "Request timestamp too old",
        });
        return;
      }

      next();
    } catch (tokenError) {
      logError(tokenError, { context: "Token verification failed" });
      res.status(401).json({
        error: "Unauthorized",
        message: "Invalid token",
      });
      return;
    }
  } catch (error) {
    logError(error, { context: "Auth middleware error" });
    res.status(500).json({
      error: "Internal Server Error",
      message: "Authentication error",
    });
    return;
  }
};
