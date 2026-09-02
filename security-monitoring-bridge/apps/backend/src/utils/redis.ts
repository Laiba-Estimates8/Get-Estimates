import { createClient, RedisClientType } from "redis";
import { logger, logError } from "./logger";

let redisClient: RedisClientType | null = null;

/**
 * Initialize and connect to Redis
 */
export const createRedisClient = (): RedisClientType => {
  if (redisClient) {
    return redisClient;
  }

  const redisUrl = process.env.REDIS_URL || process.env.UPSTASH_REDIS_URL;

  if (!redisUrl) {
    logger.warn(
      "REDIS_URL not configured, Redis functionality will be disabled",
    );
    // Return a mock client that doesn't actually connect
    return createMockRedisClient();
  }

  try {
    redisClient = createClient({
      url: redisUrl,
      socket: {
        reconnectStrategy: (retries: number) => {
          if (retries > 10) {
            logError(new Error("Max Redis reconnection attempts reached"));
            return new Error("Redis connection failed");
          }
          return retries * 100;
        },
      },
    });

    redisClient.on("error", (err) => {
      logError(err, { context: "Redis error" });
    });

    redisClient.on("connect", () => {
      logger.info("Redis connected successfully");
    });

    redisClient.on("reconnecting", () => {
      logger.warn("Redis reconnecting...");
    });

    redisClient.connect().catch((err) => {
      logError(err, { context: "Failed to connect to Redis" });
    });

    return redisClient;
  } catch (error) {
    logError(error, { context: "Redis initialization failed" });
    return createMockRedisClient();
  }
};

/**
 * Get Redis client instance
 */
export const getRedisClient = (): RedisClientType => {
  if (!redisClient) {
    return createRedisClient();
  }
  return redisClient;
};

/**
 * Check if client is connected
 */
export const isRedisConnected = async (): Promise<boolean> => {
  try {
    if (!redisClient) return false;
    const pong = await redisClient.ping();
    return pong === "PONG";
  } catch {
    return false;
  }
};

/**
 * Rate limiting key
 */
export const getRateLimitKey = (
  identifier: string,
  window: string = "1m",
): string => {
  return `ratelimit:${identifier}:${window}`;
};

/**
 * Increment rate limit counter
 */
export const incrementRateLimit = async (
  identifier: string,
  limit: number,
  windowSeconds: number = 60,
): Promise<{
  count: number;
  remaining: number;
  resetAt: number;
  available: boolean;
}> => {
  const redisUrl = process.env.REDIS_URL || process.env.UPSTASH_REDIS_URL;
  if (!redisUrl) {
    return {
      count: 0,
      remaining: limit,
      resetAt: Date.now() + windowSeconds * 1000,
      available: false,
    };
  }

  const client = getRedisClient();
  const key = getRateLimitKey(identifier);

  try {
    const count = await client.incr(key);

    if (count === 1) {
      // First request in window, set expiration
      await client.expire(key, windowSeconds);
    }

    const ttl = await client.ttl(key);
    const resetAt = Date.now() + ttl * 1000;

    return {
      count,
      remaining: Math.max(0, limit - count),
      resetAt,
      available: true,
    };
  } catch (error) {
    logError(error, { context: "Rate limit increment failed", identifier });
    // Fail open - allow request if Redis is unavailable
    return {
      count: 0,
      remaining: limit,
      resetAt: Date.now() + windowSeconds * 1000,
      available: false,
    };
  }
};

/**
 * Cache operations
 */
export const cache = {
  async get<T>(key: string): Promise<T | null> {
    const client = getRedisClient();
    try {
      const data = await client.get(key);
      if (!data) return null;
      return JSON.parse(data) as T;
    } catch (error) {
      logError(error, { context: "Cache get failed", key });
      return null;
    }
  },

  async set<T>(key: string, value: T, ttlSeconds?: number): Promise<boolean> {
    const client = getRedisClient();
    try {
      const serialized = JSON.stringify(value);
      if (ttlSeconds) {
        await client.setEx(key, ttlSeconds, serialized);
      } else {
        await client.set(key, serialized);
      }
      return true;
    } catch (error) {
      logError(error, { context: "Cache set failed", key });
      return false;
    }
  },

  async delete(key: string): Promise<boolean> {
    const client = getRedisClient();
    try {
      const result = await client.del(key);
      return result === 1;
    } catch (error) {
      logError(error, { context: "Cache delete failed", key });
      return false;
    }
  },

  async clear(pattern: string): Promise<number> {
    const client = getRedisClient();
    try {
      const keys = await client.keys(pattern);
      if (keys.length === 0) return 0;
      return await client.del(keys);
    } catch (error) {
      logError(error, { context: "Cache clear failed", pattern });
      return 0;
    }
  },
};

/**
 * Create a mock Redis client that does nothing
 * Used when Redis is not configured
 */
function createMockRedisClient(): RedisClientType {
  return {
    ping: async () => "PONG",
    incr: async () => 1,
    expire: async () => 1,
    ttl: async () => 60,
    get: async () => null,
    lPush: async () => 1,
    lTrim: async () => "OK",
    set: async () => "OK",
    setEx: async () => "OK",
    del: async () => 0,
    keys: async () => [],
    quit: async () => "OK",
    connect: async () => {
      logger.warn("Mock Redis client - not connected to actual Redis");
    },
  } as unknown as RedisClientType;
}
