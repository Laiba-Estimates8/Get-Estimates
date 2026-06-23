import { Request, Response, NextFunction } from 'express';
/**
 * Security monitoring middleware — detects and logs suspicious activity.
 * Does NOT block requests (rate limiter handles that); only records events.
 */
export declare const securityMonitor: (req: Request, _res: Response, next: NextFunction) => Promise<void>;
//# sourceMappingURL=securityMonitor.d.ts.map