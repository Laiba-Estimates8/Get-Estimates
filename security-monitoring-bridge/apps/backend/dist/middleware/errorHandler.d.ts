import { Request, Response, NextFunction } from 'express';
export declare class AppError extends Error {
    statusCode: number;
    message: string;
    details?: Record<string, any> | undefined;
    constructor(statusCode: number, message: string, details?: Record<string, any> | undefined);
}
/**
 * Global error handler middleware
 */
export declare const errorHandler: (err: Error | AppError, req: Request, res: Response, next: NextFunction) => void;
/**
 * Async error wrapper
 * Wraps async route handlers to catch errors
 */
export declare const asyncHandler: (fn: (req: Request, res: Response, next: NextFunction) => Promise<any>) => (req: Request, res: Response, next: NextFunction) => void;
/**
 * Throw AppError
 */
export declare const throwError: (statusCode: number, message: string, details?: Record<string, any>) => never;
//# sourceMappingURL=errorHandler.d.ts.map