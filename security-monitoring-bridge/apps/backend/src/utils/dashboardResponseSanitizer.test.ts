import { describe, expect, test } from "@jest/globals";
import {
  sanitizeDashboardErrorRecord,
  sanitizeDashboardGroupedErrorSummary,
} from "./dashboardResponseSanitizer";

describe("dashboardResponseSanitizer", () => {
  test("sanitizes legacy dashboard error records on read", () => {
    const sanitized = sanitizeDashboardErrorRecord({
      id: "legacy-1",
      message: "Failure for ali@example.com with bearer eyJabc.def.ghi",
      stackTrace:
        "at /Users/private/app/file.dart token=secret-token-1234567890",
      context: {
        email: "ali@example.com",
        screen: "diagnostics",
        phone: "+92 300 1234567",
      },
      customData: {
        authorization: "Bearer abcdefghijklmnopqrstuvwxyz123456",
        operation: "monitoring_verification",
      },
    });

    expect(sanitized.message).toContain("[EMAIL]");
    expect(sanitized.message).toContain("[TOKEN]");
    expect(sanitized.stackTrace).toContain("[PRIVATE_PATH]");
    expect(sanitized.stackTrace).toContain("token=[REDACTED]");
    expect(sanitized.context).toEqual({
      email: "[REDACTED]",
      screen: "diagnostics",
      phone: "[REDACTED]",
    });
    expect(sanitized.customData).toEqual({
      authorization: "[REDACTED]",
      operation: "monitoring_verification",
    });
  });

  test("sanitizes grouped error summaries before returning them", () => {
    const summary = sanitizeDashboardGroupedErrorSummary({
      type: "Verification for ali@example.com",
      count: 3,
      firstOccurrence: "2026-06-26T12:00:00.000Z",
      lastOccurrence: "2026-06-27T12:00:00.000Z",
      resolvedCount: 1,
      latestMessage: "Verification for ali@example.com",
      latestSeverity: "info",
      latestErrorType: "VerificationEvent",
      latestContext: {
        environment: "debug",
      },
      latestCustomData: {
        screen: "diagnostics",
      },
      latestId: "event-1",
    });

    expect(summary).toEqual({
      type: "Verification for [EMAIL]",
      count: 3,
      firstOccurrence: "2026-06-26T12:00:00.000Z",
      lastOccurrence: "2026-06-27T12:00:00.000Z",
      resolvedCount: 1,
      latestMessage: "Verification for [EMAIL]",
      latestSeverity: "info",
      latestErrorType: "VerificationEvent",
      latestContext: {
        environment: "debug",
      },
      latestCustomData: {
        screen: "diagnostics",
      },
      latestId: "event-1",
    });
  });
});
