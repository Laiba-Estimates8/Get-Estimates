import express, { Application, Request, Response, NextFunction } from "express";
import helmet from "helmet";
import cors from "cors";
import dotenv from "dotenv";
import { createRedisClient } from "./utils/redis";
import { ensureFirebaseInitialized, getDb } from "./utils/firebase";
import { logger } from "./utils/logger";
import { errorHandler } from "./middleware/errorHandler";
import { requestValidator } from "./middleware/validation";
import { rateLimiter } from "./middleware/rateLimit";
import { authMiddleware } from "./middleware/auth";
import { piiRedaction } from "./middleware/piiRedaction";
import { securityMonitor } from "./middleware/securityMonitor";
import errorRoutes from "./routes/errors";
import dashboardRoutes from "./routes/dashboard";
import securityProgramRoutes from "./routes/securityProgram";
import healthRoutes from "./routes/health";

// Load environment variables
dotenv.config({ path: ".env.local" });
dotenv.config();

const app: Application = express();
app.set("trust proxy", 1);
const PORT = process.env.PORT || 8080;
const NODE_ENV = process.env.NODE_ENV || "development";

const PLACEHOLDER_SECRETS = new Set([
  "monitoring-sdk-default-key-change-in-production",
  "monitoring-dashboard-default-key-change-in-production",
]);

export function validateRequiredEnvironment() {
  const required = ["MONITORING_SDK_API_KEY", "MONITORING_DASHBOARD_API_KEY"];

  if (NODE_ENV === "production") {
    required.push("ALLOWED_ORIGINS");
  }

  const missing = required.filter((name) => !process.env[name]?.trim());
  const weakSecrets = [
    "MONITORING_SDK_API_KEY",
    "MONITORING_DASHBOARD_API_KEY",
  ].filter((name) => {
    const value = process.env[name]?.trim() || "";
    return (
      value.length > 0 && (value.length < 32 || PLACEHOLDER_SECRETS.has(value))
    );
  });
  const previousDashboardKey =
    process.env.MONITORING_DASHBOARD_API_KEY_PREVIOUS?.trim() || "";
  if (previousDashboardKey && previousDashboardKey.length < 32) {
    weakSecrets.push("MONITORING_DASHBOARD_API_KEY_PREVIOUS");
  }
  const previousSdkKey =
    process.env.MONITORING_SDK_API_KEY_PREVIOUS?.trim() || "";
  if (
    previousSdkKey &&
    (previousSdkKey.length < 32 || PLACEHOLDER_SECRETS.has(previousSdkKey))
  ) {
    weakSecrets.push("MONITORING_SDK_API_KEY_PREVIOUS");
  }
  const redisConfigured = Boolean(
    process.env.REDIS_URL?.trim() || process.env.UPSTASH_REDIS_URL?.trim(),
  );
  const configuredOrigins = (process.env.ALLOWED_ORIGINS || "")
    .split(",")
    .map((origin) => origin.trim())
    .filter(Boolean);
  const invalidOrigins = configuredOrigins.filter((origin) => origin === "*");

  if (
    missing.length > 0 ||
    weakSecrets.length > 0 ||
    invalidOrigins.length > 0 ||
    (NODE_ENV === "production" && !redisConfigured)
  ) {
    logger.error({
      message: "Invalid monitoring environment configuration",
      missing,
      weakSecrets,
      redisConfigured,
      invalidOrigins,
    });

    if (NODE_ENV === "production") {
      throw new Error(
        "Monitoring production environment is not securely configured",
      );
    }
  }
}

validateRequiredEnvironment();

// Initialize Firebase Admin
ensureFirebaseInitialized();

// Initialize Redis
const redis = createRedisClient();

// ============================================================================
// MIDDLEWARE
// ============================================================================

// Security middleware
app.use(helmet());
app.use(
  cors({
    origin: (process.env.ALLOWED_ORIGINS || "http://localhost:3000")
      .split(",")
      .map((origin) => origin.trim())
      .filter(Boolean),
    credentials: true,
  }),
);

// Body parser
app.use(express.json({ limit: "1mb" }));

// Request logging
app.use((req: Request, res: Response, next: NextFunction) => {
  const start = Date.now();

  res.on("finish", () => {
    const duration = Date.now() - start;
    logger.info({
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
app.use(securityMonitor);

// Rate limiting
app.use("/api/", rateLimiter);

// Request validation
app.use("/api/", requestValidator);

// ============================================================================
// ROUTES
// ============================================================================

// Health check (no auth required)
app.use("/health", healthRoutes);

// Authentication for protected API routes
app.use("/api/", authMiddleware);

// PII redaction — strips sensitive data after auth so signature verification
// still runs against the raw client body.
app.use("/api/v1/errors/", piiRedaction);

// Dashboard endpoints
app.use("/api/v1/dashboard", dashboardRoutes);
app.use("/api/v1/dashboard/security-program", securityProgramRoutes);

// Error logging endpoints
app.use("/api/v1/errors", errorRoutes);

// ============================================================================
// 404 HANDLER
// ============================================================================

app.use((req: Request, res: Response) => {
  res.status(404).json({
    error: "Not Found",
    message: `Route ${req.method} ${req.path} does not exist`,
    timestamp: new Date().toISOString(),
  });
});

// ============================================================================
// ERROR HANDLER
// ============================================================================

app.use(errorHandler);

// ============================================================================
// GRACEFUL SHUTDOWN
// ============================================================================

let server: any = null;

const gracefulShutdown = async (signal: string) => {
  logger.info(`Received ${signal}, starting graceful shutdown...`);

  if (server) {
    server.close(async () => {
      logger.info("HTTP server closed");

      // Close database connections if Firebase was initialized
      try {
        const db = getDb();
        await db.terminate();
        logger.info("Firestore connection closed");
      } catch (error) {
        logger.warn("Firestore termination skipped or failed", error);
      }

      // Close Redis connection
      await redis.quit();
      logger.info("Redis connection closed");

      // Exit process
      process.exit(0);
    });
  }
};

process.on("SIGTERM", () => gracefulShutdown("SIGTERM"));
process.on("SIGINT", () => gracefulShutdown("SIGINT"));

// ============================================================================
// SERVER START
// ============================================================================

export const startServer = (): Promise<void> => {
  return new Promise((resolve, reject) => {
    try {
      server = app.listen(PORT, () => {
        logger.info({
          message: "Server started successfully",
          port: PORT,
          environment: NODE_ENV,
          timestamp: new Date().toISOString(),
        });
        resolve();
      });

      server.on("error", (error: any) => {
        logger.error("Server error:", error);
        reject(error);
      });
    } catch (error) {
      logger.error("Failed to start server:", error);
      reject(error);
    }
  });
};

// Start server if this is main module
if (require.main === module) {
  startServer().catch((error) => {
    logger.error("Fatal error:", error);
    process.exit(1);
  });
}

// Export app for testing
export default app;
export { redis };
