import { describe, expect, test } from "@jest/globals";
import {
  MAX_EVENT_BYTES,
  anonymizeIdentifier,
  sanitizeMonitoringEvent,
  sanitizeString,
  sanitizeValue,
} from "./monitoringSanitizer";

describe("monitoringSanitizer", () => {
  test("preserves ISO-like log timestamps", () => {
    expect(sanitizeString("2026-09-01 15:03:46")).toBe(
      "2026-09-01 15:03:46",
    );
  });

  test("redacts recursive nested metadata and headers", () => {
    const result = sanitizeMonitoringEvent({
      message: "OTP 123456 sent to ali@example.com at +92 300 1234567",
      errorType: "TestError",
      context: {
        metadata: {
          email: "ali@example.com",
          phone: "+923001234567",
          headers: {
            authorization: "Bearer super-secret-token-value-1234567890",
            deviceId: "device-123",
          },
        },
      },
    }).sanitized;

    expect(result.message).toContain("[EMAIL]");
    expect(result.message).toContain("[PHONE]");
    expect(result.message).toContain("[REDACTED]");
    expect(
      (
        (result.context as Record<string, unknown>).metadata as Record<
          string,
          unknown
        >
      ).email,
    ).toBe("[REDACTED]");
    expect(
      (
        (
          (result.context as Record<string, unknown>).metadata as Record<
            string,
            unknown
          >
        ).headers as Record<string, unknown>
      ).authorization,
    ).toBe("[REDACTED]");
    expect(
      (
        (
          (result.context as Record<string, unknown>).metadata as Record<
            string,
            unknown
          >
        ).headers as Record<string, unknown>
      ).deviceId,
    ).toBe(anonymizeIdentifier("device-123"));
  });

  test("redacts email, phone, jwt, bearer token, and private urls in strings", () => {
    const sanitized = sanitizeString(
      "Reach me@example.com, token eyJhbGciOiJIUzI1NiJ9.payload.sig, Bearer abcdefghijklmnopqrstuvwxyz123456, and https://example.com/private/file.png?token=secret",
    );

    expect(sanitized).toContain("[EMAIL]");
    expect(sanitized).toContain("[TOKEN]");
    expect(sanitized).toContain("https://example.com[PRIVATE_PATH]");
  });

  test("redacts nested metadata custom fields and hashed identifiers", () => {
    const sanitized = sanitizeValue({
      userId: "user-42",
      metadata: {
        customFields: {
          accessToken: "secret-token",
          messageText: "private chat body",
        },
      },
    }) as Record<string, unknown>;

    expect(sanitized.userId).toBe(anonymizeIdentifier("user-42"));
    expect(
      (
        (sanitized.metadata as Record<string, unknown>).customFields as Record<
          string,
          unknown
        >
      ).accessToken,
    ).toBe("[REDACTED]");
    expect(
      (
        (sanitized.metadata as Record<string, unknown>).customFields as Record<
          string,
          unknown
        >
      ).messageText,
    ).toBe("[REDACTED]");
  });

  test("rejects oversized sanitized events", () => {
    const oversizedArray = Array.from({ length: 100 }, () => "x".repeat(2048));

    expect(() =>
      sanitizeMonitoringEvent({
        message: "large payload",
        errorType: "LargePayloadError",
        customData: {
          oversizedArray,
        },
      }),
    ).toThrow(`${MAX_EVENT_BYTES}`);
  });

  test("authorization header values are not stored", () => {
    const result = sanitizeMonitoringEvent({
      message: "request failed",
      errorType: "HeaderTest",
      headers: {
        Authorization: "Bearer secret-value",
        xApiKey: "api-key-value",
      },
    }).sanitized;

    expect((result.headers as Record<string, unknown>).Authorization).toBe(
      "[REDACTED]",
    );
    expect((result.headers as Record<string, unknown>).xApiKey).toBe(
      "[REDACTED]",
    );
  });
});
