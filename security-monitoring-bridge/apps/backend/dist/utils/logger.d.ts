import winston from 'winston';
export declare const logger: winston.Logger;
export declare const logError: (error: Error | unknown, context?: Record<string, any>) => void;
export declare const logInfo: (message: string, data?: Record<string, any>) => void;
export declare const logWarn: (message: string, data?: Record<string, any>) => void;
export declare const logDebug: (message: string, data?: Record<string, any>) => void;
export declare const logRequest: (method: string, path: string, statusCode: number, duration: number, userId?: string, deviceId?: string) => void;
//# sourceMappingURL=logger.d.ts.map