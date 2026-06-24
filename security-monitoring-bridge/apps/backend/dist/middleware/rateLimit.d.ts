import { Request, Response, NextFunction } from 'express';
/**
 * Rate limiting middleware
 */
export declare const rateLimiter: (req: Request, res: Response, next: NextFunction) => Promise<Response<any, Record<string, any>> | undefined>;
/**
 * Stricter rate limiter for sensitive endpoints
 */
export declare const strictRateLimiter: (req: Request, res: Response, next: NextFunction) => Promise<Response<any, Record<string, any>> | undefined>;
//# sourceMappingURL=rateLimit.d.ts.map