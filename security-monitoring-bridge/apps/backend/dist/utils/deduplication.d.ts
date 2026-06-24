interface ErrorReport {
    message: string;
    errorType: string;
    stackTrace: string;
    userId?: string;
}
/**
 * Check if error is a duplicate of recent errors
 * Returns true if this is a duplicate
 */
export declare function deduplicateError(error: ErrorReport): Promise<boolean>;
/**
 * Merge duplicate errors into a single group
 */
export declare function groupDuplicateErrors(): Promise<void>;
export {};
//# sourceMappingURL=deduplication.d.ts.map