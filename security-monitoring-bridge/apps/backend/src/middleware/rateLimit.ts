import { Request, Response, NextFunction } from "express";
import { incrementRateLimit } from "../utils/redis";
import { logger } from "../utils/logger";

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
    "/api/v1/errors/report": {
      windowSeconds: 60,
      maxRequests: 30, // was 100 — single error/2s per device
    },
    "/api/v1/errors/report-batch": {
      windowSeconds: 60,
      maxRequests: 10, // batch uploads should be infrequent
    },
  },
};

interface LocalCounter {
  count: number;
  resetAt: number;
}

const MAX_LOCAL_COUNTERS = 10_000;
const localCounters = new Map<string, LocalCounter>();

function trimLocalCounters(now: number): void {
  if (localCounters.size <= MAX_LOCAL_COUNTERS) {
    return;
  }

  for (const [key, value] of localCounters) {
    if (value.resetAt <= now || localCounters.size > MAX_LOCAL_COUNTERS) {
      localCounters.delete(key);
    }
  }
}

function incrementLocalRateLimit(
  identifier: string,
  windowSeconds: number,
): LocalCounter {
  const now = Date.now();
  const current = localCounters.get(identifier);

  if (!current || current.resetAt <= now) {
    const next = { count: 1, resetAt: now + windowSeconds * 1000 };
    localCounters.set(identifier, next);
    trimLocalCounters(now);
    return next;
  }

  current.count += 1;

  trimLocalCounters(now);

  return current;
}

function withLocalFallback(
  result: Awaited<ReturnType<typeof incrementRateLimit>>,
  identifier: string,
  limit: number,
  windowSeconds: number,
) {
  if (result.available) {
    return result;
  }

  const local = incrementLocalRateLimit(identifier, windowSeconds);
  return {
    count: local.count,
    remaining: Math.max(0, limit - local.count),
    resetAt: local.resetAt,
    available: false,
  };
}

/**
 * Rate limiting middleware
 */
export const rateLimiter = async (
  req: Request,
  res: Response,
  next: NextFunction,
) => {
  try {
    const ip = req.ip || "unknown";
    const deviceId = req.headers["x-device-id"] as string;
    const endpoint = req.originalUrl.split("?")[0] || req.path;

    // Check global rate limit (per IP)
    const ipLimit = LIMITS.global;
    const ipKey = `ratelimit:ip:${ip}`;
    const ipResult = withLocalFallback(
      await incrementRateLimit(
        ipKey,
        ipLimit.maxRequests,
        ipLimit.windowSeconds,
      ),
      ipKey,
      ipLimit.maxRequests,
      ipLimit.windowSeconds,
    );

    if (ipResult.count > ipLimit.maxRequests) {
      logger.warn({
        message: "Rate limit exceeded (IP)",
        ip,
        count: ipResult.count,
        limit: ipLimit.maxRequests,
      });

      return res.status(429).json({
        error: "Too Many Requests",
        message: "Rate limit exceeded",
        retryAfter: Math.ceil((ipResult.resetAt - Date.now()) / 1000),
      });
    }

    // Check device rate limit
    if (deviceId) {
      const deviceLimit = LIMITS.device;
      const deviceKey = `ratelimit:device:${deviceId}`;
      const deviceResult = withLocalFallback(
        await incrementRateLimit(
          deviceKey,
          deviceLimit.maxRequests,
          deviceLimit.windowSeconds,
        ),
        deviceKey,
        deviceLimit.maxRequests,
        deviceLimit.windowSeconds,
      );

      if (deviceResult.count > deviceLimit.maxRequests) {
        logger.warn({
          message: "Rate limit exceeded (device)",
          deviceId,
          count: deviceResult.count,
          limit: deviceLimit.maxRequests,
        });

        return res.status(429).json({
          error: "Too Many Requests",
          message: "Rate limit exceeded",
          retryAfter: Math.ceil((deviceResult.resetAt - Date.now()) / 1000),
        });
      }
    }

    // Check endpoint-specific rate limit
    const endpointLimit =
      LIMITS.endpoints[endpoint as keyof typeof LIMITS.endpoints];
    if (endpointLimit) {
      const endpointKey = deviceId
        ? `ratelimit:endpoint:${endpoint}:${deviceId}`
        : `ratelimit:endpoint:${endpoint}:${ip}`;

      const endpointResult = withLocalFallback(
        await incrementRateLimit(
          endpointKey,
          endpointLimit.maxRequests,
          endpointLimit.windowSeconds,
        ),
        endpointKey,
        endpointLimit.maxRequests,
        endpointLimit.windowSeconds,
      );

      if (endpointResult.count > endpointLimit.maxRequests) {
        logger.warn({
          message: "Rate limit exceeded (endpoint)",
          endpoint,
          deviceId,
          ip,
          count: endpointResult.count,
          limit: endpointLimit.maxRequests,
        });

        return res.status(429).json({
          error: "Too Many Requests",
          message: "Rate limit exceeded for this endpoint",
          retryAfter: Math.ceil((endpointResult.resetAt - Date.now()) / 1000),
        });
      }
    }

    // Add rate limit info to response headers
    res.set({
      "X-RateLimit-Limit": String(ipLimit.maxRequests),
      "X-RateLimit-Remaining": String(ipResult.remaining),
      "X-RateLimit-Reset": String(Math.ceil(ipResult.resetAt / 1000)),
    });

    next();
  } catch (error) {
    logger.error({
      message: "Rate limiter error",
      error: error instanceof Error ? error.message : String(error),
    });

    // Fail open - allow request if rate limiting fails
    next();
  }
};

/**
 * Stricter rate limiter for sensitive endpoints
 */
export const strictRateLimiter = async (
  req: Request,
  res: Response,
  next: NextFunction,
) => {
  try {
    const deviceId = req.headers["x-device-id"] as string;
    const ip = req.ip || "unknown";

    // Use device ID if available, otherwise IP
    const identifier = deviceId || ip;

    // 10 requests per minute per device/IP
    const result = await incrementRateLimit(
      `ratelimit:strict:${identifier}`,
      10,
      60,
    );

    if (!result.available) {
      logger.error({
        message:
          "Sensitive operation denied because distributed rate limiting is unavailable",
        identifier,
      });
      return res.status(503).json({
        error: "Service Unavailable",
        message: "Security rate limiting is temporarily unavailable",
      });
    }

    if (result.count > 10) {
      return res.status(429).json({
        error: "Too Many Requests",
        message: "Too many requests for this sensitive operation",
        retryAfter: Math.ceil((result.resetAt - Date.now()) / 1000),
      });
    }

    res.set({
      "X-RateLimit-Limit": "10",
      "X-RateLimit-Remaining": String(result.remaining),
      "X-RateLimit-Reset": String(Math.ceil(result.resetAt / 1000)),
    });

    next();
  } catch (error) {
    logger.error({
      message: "Strict rate limiter error",
      error: error instanceof Error ? error.message : String(error),
    });
    return res.status(503).json({
      error: "Service Unavailable",
      message: "Security rate limiting is temporarily unavailable",
    });
  }
};
