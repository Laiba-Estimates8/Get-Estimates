import {
  MAX_ERROR_TYPE_LENGTH,
  sanitizeMonitoringPayload,
  sanitizeString,
} from "./monitoringSanitizer";

type DashboardErrorRecord = {
  id?: unknown;
  message?: unknown;
  severity?: unknown;
  errorType?: unknown;
  stackTrace?: unknown;
  userId?: unknown;
  createdAt?: unknown;
  resolvedAt?: unknown;
  context?: unknown;
  customData?: unknown;
};

export function sanitizeDashboardErrorRecord<T extends DashboardErrorRecord>(
  value: T,
): Record<string, unknown> {
  return sanitizeMonitoringPayload(value).sanitized;
}

export function sanitizeDashboardGroupedErrorSummary(value: {
  type?: unknown;
  count?: unknown;
  firstOccurrence?: unknown;
  lastOccurrence?: unknown;
  resolvedCount?: unknown;
  latestMessage?: unknown;
  latestSeverity?: unknown;
  latestErrorType?: unknown;
  latestContext?: unknown;
  latestCustomData?: unknown;
  latestId?: unknown;
}): {
  type: string;
  count: number;
  firstOccurrence: string;
  lastOccurrence: string;
  resolvedCount: number;
  latestMessage: string;
  latestSeverity: string;
  latestErrorType: string;
  latestContext?: Record<string, unknown>;
  latestCustomData?: Record<string, unknown>;
  latestId: string;
} {
  const sanitized = sanitizeMonitoringPayload({
    latestMessage: value.latestMessage,
    latestSeverity: value.latestSeverity,
    latestErrorType: value.latestErrorType,
    latestContext: value.latestContext,
    latestCustomData: value.latestCustomData,
    latestId: value.latestId,
  }).sanitized;

  return {
    type: sanitizeString(String(value.type ?? "UnknownError"), {
      maxLength: MAX_ERROR_TYPE_LENGTH,
    }),
    count:
      typeof value.count === "number" ? value.count : Number(value.count ?? 0),
    firstOccurrence: String(value.firstOccurrence ?? new Date().toISOString()),
    lastOccurrence: String(value.lastOccurrence ?? new Date().toISOString()),
    resolvedCount:
      typeof value.resolvedCount === "number"
        ? value.resolvedCount
        : Number(value.resolvedCount ?? 0),
    latestMessage: String(
      sanitized.latestMessage ??
        value.latestMessage ??
        value.type ??
        "Unknown event",
    ),
    latestSeverity: String(
      sanitized.latestSeverity ?? value.latestSeverity ?? "medium",
    ),
    latestErrorType: String(
      sanitized.latestErrorType ??
        value.latestErrorType ??
        value.type ??
        "UnknownError",
    ),
    latestContext:
      sanitized.latestContext &&
      typeof sanitized.latestContext === "object" &&
      !Array.isArray(sanitized.latestContext)
        ? (sanitized.latestContext as Record<string, unknown>)
        : undefined,
    latestCustomData:
      sanitized.latestCustomData &&
      typeof sanitized.latestCustomData === "object" &&
      !Array.isArray(sanitized.latestCustomData)
        ? (sanitized.latestCustomData as Record<string, unknown>)
        : undefined,
    latestId: String(sanitized.latestId ?? value.latestId ?? ""),
  };
}
