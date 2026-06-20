interface AlertEmailOptions {
    subject: string;
    errorType?: string;
    appVersion?: string;
    userId?: string;
    timestamp?: string;
    errorCount?: number;
    criticalCount?: number;
    [key: string]: any;
}
export declare function sendAlertEmail(options: AlertEmailOptions): Promise<boolean>;
export {};
//# sourceMappingURL=email.d.ts.map