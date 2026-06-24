import { Request, Response, NextFunction } from 'express';
import Joi from 'joi';
/**
 * Validate request body against schema
 */
export declare const validateBody: (schema: Joi.ObjectSchema) => (req: Request, res: Response, next: NextFunction) => Response<any, Record<string, any>> | undefined;
/**
 * Validate request headers
 */
export declare const validateHeaders: (requiredHeaders: string[]) => (req: Request, res: Response, next: NextFunction) => Response<any, Record<string, any>> | undefined;
/**
 * General request validator middleware
 */
export declare const requestValidator: (req: Request, res: Response, next: NextFunction) => Response<any, Record<string, any>> | undefined;
export declare const schemas: {
    errorReport: Joi.ObjectSchema<any>;
    batchErrorReport: Joi.ObjectSchema<any>;
};
//# sourceMappingURL=validation.d.ts.map