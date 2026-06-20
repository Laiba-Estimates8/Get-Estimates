import { RedisClientType } from 'redis';
/**
 * Initialize and connect to Redis
 */
export declare const createRedisClient: () => RedisClientType;
/**
 * Get Redis client instance
 */
export declare const getRedisClient: () => RedisClientType;
/**
 * Check if client is connected
 */
export declare const isRedisConnected: () => Promise<boolean>;
/**
 * Rate limiting key
 */
export declare const getRateLimitKey: (identifier: string, window?: string) => string;
/**
 * Increment rate limit counter
 */
export declare const incrementRateLimit: (identifier: string, limit: number, windowSeconds?: number) => Promise<{
    count: number;
    remaining: number;
    resetAt: number;
}>;
/**
 * Cache operations
 */
export declare const cache: {
    get<T>(key: string): Promise<T | null>;
    set<T>(key: string, value: T, ttlSeconds?: number): Promise<boolean>;
    delete(key: string): Promise<boolean>;
    clear(pattern: string): Promise<number>;
};
//# sourceMappingURL=redis.d.ts.map