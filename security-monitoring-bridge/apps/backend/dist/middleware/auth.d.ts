import { Request, Response, NextFunction } from 'express';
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
/**
 * Firebase Auth middleware
 * Verifies Firebase ID token in Authorization header
 */
export declare const authMiddleware: (req: Request, res: Response, next: NextFunction) => Promise<void>;
/**
 * Optional auth - doesn't fail if token is invalid
 * Used for endpoints that can work with or without auth
 */
export declare const optionalAuth: (req: Request, res: Response, next: NextFunction) => Promise<void>;
/**
 * Check if user has specific role
 */
export declare const requireRole: (allowedRoles: string[]) => (req: Request, res: Response, next: NextFunction) => Response<any, Record<string, any>> | undefined;
//# sourceMappingURL=auth.d.ts.map