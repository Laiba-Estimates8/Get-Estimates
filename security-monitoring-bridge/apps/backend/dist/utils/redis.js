"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.cache = exports.incrementRateLimit = exports.getRateLimitKey = exports.isRedisConnected = exports.getRedisClient = exports.createRedisClient = void 0;
const redis_1 = require("redis");
const logger_1 = require("./logger");
let redisClient = null;
/**
 * Initialize and connect to Redis
 */
const createRedisClient = () => {
    if (redisClient) {
        return redisClient;
    }
    const redisUrl = process.env.REDIS_URL;
    if (!redisUrl) {
        logger_1.logger.warn('REDIS_URL not configured, Redis functionality will be disabled');
        // Return a mock client that doesn't actually connect
        return createMockRedisClient();
    }
    try {
        redisClient = (0, redis_1.createClient)({
            url: redisUrl,
            socket: {
                reconnectStrategy: (retries) => {
                    if (retries > 10) {
                        (0, logger_1.logError)(new Error('Max Redis reconnection attempts reached'));
                        return new Error('Redis connection failed');
                    }
                    return retries * 100;
                },
            },
        });
        redisClient.on('error', (err) => {
            (0, logger_1.logError)(err, { context: 'Redis error' });
        });
        redisClient.on('connect', () => {
            logger_1.logger.info('Redis connected successfully');
        });
        redisClient.on('reconnecting', () => {
            logger_1.logger.warn('Redis reconnecting...');
        });
        redisClient.connect().catch((err) => {
            (0, logger_1.logError)(err, { context: 'Failed to connect to Redis' });
        });
        return redisClient;
    }
    catch (error) {
        (0, logger_1.logError)(error, { context: 'Redis initialization failed' });
        return createMockRedisClient();
    }
};
exports.createRedisClient = createRedisClient;
/**
 * Get Redis client instance
 */
const getRedisClient = () => {
    if (!redisClient) {
        return (0, exports.createRedisClient)();
    }
    return redisClient;
};
exports.getRedisClient = getRedisClient;
/**
 * Check if client is connected
 */
const isRedisConnected = async () => {
    try {
        if (!redisClient)
            return false;
        const pong = await redisClient.ping();
        return pong === 'PONG';
    }
    catch {
        return false;
    }
};
exports.isRedisConnected = isRedisConnected;
/**
 * Rate limiting key
 */
const getRateLimitKey = (identifier, window = '1m') => {
    return `ratelimit:${identifier}:${window}`;
};
exports.getRateLimitKey = getRateLimitKey;
/**
 * Increment rate limit counter
 */
const incrementRateLimit = async (identifier, limit, windowSeconds = 60) => {
    const client = (0, exports.getRedisClient)();
    const key = (0, exports.getRateLimitKey)(identifier);
    try {
        const count = await client.incr(key);
        if (count === 1) {
            // First request in window, set expiration
            await client.expire(key, windowSeconds);
        }
        const ttl = await client.ttl(key);
        const resetAt = Date.now() + (ttl * 1000);
        return {
            count,
            remaining: Math.max(0, limit - count),
            resetAt,
        };
    }
    catch (error) {
        (0, logger_1.logError)(error, { context: 'Rate limit increment failed', identifier });
        // Fail open - allow request if Redis is unavailable
        return {
            count: 0,
            remaining: limit,
            resetAt: Date.now() + windowSeconds * 1000,
        };
    }
};
exports.incrementRateLimit = incrementRateLimit;
/**
 * Cache operations
 */
exports.cache = {
    async get(key) {
        const client = (0, exports.getRedisClient)();
        try {
            const data = await client.get(key);
            if (!data)
                return null;
            return JSON.parse(data);
        }
        catch (error) {
            (0, logger_1.logError)(error, { context: 'Cache get failed', key });
            return null;
        }
    },
    async set(key, value, ttlSeconds) {
        const client = (0, exports.getRedisClient)();
        try {
            const serialized = JSON.stringify(value);
            if (ttlSeconds) {
                await client.setEx(key, ttlSeconds, serialized);
            }
            else {
                await client.set(key, serialized);
            }
            return true;
        }
        catch (error) {
            (0, logger_1.logError)(error, { context: 'Cache set failed', key });
            return false;
        }
    },
    async delete(key) {
        const client = (0, exports.getRedisClient)();
        try {
            const result = await client.del(key);
            return result === 1;
        }
        catch (error) {
            (0, logger_1.logError)(error, { context: 'Cache delete failed', key });
            return false;
        }
    },
    async clear(pattern) {
        const client = (0, exports.getRedisClient)();
        try {
            const keys = await client.keys(pattern);
            if (keys.length === 0)
                return 0;
            return await client.del(keys);
        }
        catch (error) {
            (0, logger_1.logError)(error, { context: 'Cache clear failed', pattern });
            return 0;
        }
    },
};
/**
 * Create a mock Redis client that does nothing
 * Used when Redis is not configured
 */
function createMockRedisClient() {
    return {
        ping: async () => 'PONG',
        incr: async () => 1,
        expire: async () => 1,
        ttl: async () => 60,
        get: async () => null,
        lPush: async () => 1,
        lTrim: async () => 'OK',
        set: async () => 'OK',
        setEx: async () => 'OK',
        del: async () => 0,
        keys: async () => [],
        quit: async () => 'OK',
        connect: async () => {
            logger_1.logger.warn('Mock Redis client - not connected to actual Redis');
        },
    };
}
//# sourceMappingURL=redis.js.map