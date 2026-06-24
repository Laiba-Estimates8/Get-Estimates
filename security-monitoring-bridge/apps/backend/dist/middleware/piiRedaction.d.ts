import { Request, Response, NextFunction } from 'express';
declare function redactString(value: string): string;
declare function redactObject(obj: unknown, depth?: number): unknown;
/**
 * PII Redaction Middleware — strips sensitive data from incoming error reports
 * before they are stored in Firestore.
 */
export declare const piiRedaction: (req: Request, _res: Response, next: NextFunction) => void;
export { redactString, redactObject };
//# sourceMappingURL=piiRedaction.d.ts.map