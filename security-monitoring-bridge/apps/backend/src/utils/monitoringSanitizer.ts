import crypto from "node:crypto";

export const MAX_REQUEST_BODY_BYTES = 1024 * 1024;
export const MAX_EVENT_BYTES = 64 * 1024;
export const MAX_BATCH_BYTES = 256 * 1024;
export const MAX_STRING_LENGTH = 2048;
export const MAX_MESSAGE_LENGTH = 500;
export const MAX_ERROR_TYPE_LENGTH = 100;
export const MAX_STACKTRACE_LENGTH = 5000;
export const MAX_ARRAY_ITEMS = 100;
export const MAX_OBJECT_KEYS = 100;
const MAX_RECURSION_DEPTH = 8;

const REDACTED = "[REDACTED]";
const EMAIL = "[EMAIL]";
const PHONE = "[PHONE]";
const TOKEN = "[TOKEN]";
const PRIVATE_PATH = "[PRIVATE_PATH]";
const TRUNCATED_SUFFIX = "…[TRUNCATED]";

const HASHED_IDENTIFIER_KEYS = new Set(["userid", "uid", "deviceid"]);

const SENSITIVE_KEY_PATTERNS = [
  /token/i,
  /^auth/i,
  /authorization/i,
  /password/i,
  /^otp$/i,
  /^code$/i,
  /^pin$/i,
  /secret/i,
  /apikey/i,
  /api_key/i,
  /^fcm$/i,
  /^firebasetoken$/i,
  /^accesstoken$/i,
  /^refreshtoken$/i,
  /^phone$/i,
  /^email$/i,
  /^payment/i,
  /^card/i,
  /^cnic$/i,
  /^address$/i,
  /^location$/i,
  /^lat(itude)?$/i,
  /^lng$/i,
  /^longitude$/i,
  /^fileurl$/i,
  /^imageurl$/i,
  /^photourl$/i,
  /^chat$/i,
  /^messagetext$/i,
];

const STRING_PATTERNS: Array<{ pattern: RegExp; replacement: string }> = [
  {
    pattern: /\b(password|passwd|secret|token|api[_-]?key)=([^\s&]+)/gi,
    replacement: "$1=[REDACTED]",
  },
  {
    pattern: /[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}/g,
    replacement: EMAIL,
  },
  {
    pattern:
      /(?:\+92|0092|0)[\s-]?[0-9]{3}[\s-]?[0-9]{7}|\+[1-9]\d{0,2}[\s().-]{0,3}\d(?:[\s().-]?\d){7,13}/g,
    replacement: PHONE,
  },
  {
    pattern: /eyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+/g,
    replacement: TOKEN,
  },
  {
    pattern: /\bBearer\s+[A-Za-z0-9\-._~+/]+=*\b/gi,
    replacement: `Bearer ${TOKEN}`,
  },
  {
    pattern:
      /\b(?=[A-Za-z0-9_-]{32,}\b)(?=.*[A-Za-z])(?=.*\d)[A-Za-z0-9_-]+\b/g,
    replacement: TOKEN,
  },
  {
    pattern: /(?:file:\/\/)?\/(?:private|Users|home|var|tmp)\/[^\s"'<>]+/g,
    replacement: PRIVATE_PATH,
  },
];

type JsonLike =
  string | number | boolean | null | JsonLike[] | { [key: string]: JsonLike };

function truncateString(value: string, maxLength: number): string {
  if (value.length <= maxLength) {
    return value;
  }

  return `${value.slice(0, Math.max(0, maxLength - TRUNCATED_SUFFIX.length))}${TRUNCATED_SUFFIX}`;
}

function normalizeKey(key: string): string {
  return key.replace(/[^a-z0-9]/gi, "").toLowerCase();
}

function shouldHashIdentifier(key: string): boolean {
  return HASHED_IDENTIFIER_KEYS.has(normalizeKey(key));
}

function shouldRedactKey(key: string): boolean {
  if (shouldHashIdentifier(key)) {
    return true;
  }

  return SENSITIVE_KEY_PATTERNS.some((pattern) =>
    pattern.test(normalizeKey(key)),
  );
}

function redactOtpSequences(value: string): string {
  return value
    .replace(/(\b(?:otp|code|pin)\b[^0-9]{0,12})(\d{4,8})/gi, `$1${REDACTED}`)
    .replace(/(\d{4,8})([^0-9]{0,12}\b(?:otp|code|pin)\b)/gi, `${REDACTED}$2`);
}

function sanitizeUrlString(value: string): string {
  return value.replace(/https?:\/\/[^\s"'<>]+/gi, (candidate) => {
    try {
      const url = new URL(candidate);
      let mutated = false;

      for (const [key] of url.searchParams.entries()) {
        if (shouldRedactKey(key)) {
          url.searchParams.set(key, REDACTED);
          mutated = true;
        }
      }

      if (/\/(?:private|users|home|var|tmp)\//i.test(url.pathname)) {
        url.pathname = `/${PRIVATE_PATH}`;
        mutated = true;
      }

      return mutated ? url.toString() : candidate;
    } catch {
      return candidate;
    }
  });
}

export function anonymizeIdentifier(value: unknown): string {
  const normalized =
    typeof value === "string" ? value.trim() : String(value ?? "").trim();
  if (!normalized) {
    return REDACTED;
  }

  const digest = crypto.createHash("sha256").update(normalized).digest("hex");
  return `sha256:${digest}`;
}

export function sanitizeString(
  value: string,
  options: { maxLength?: number } = {},
): string {
  let result = value;

  for (const { pattern, replacement } of STRING_PATTERNS) {
    result = result.replace(pattern, replacement);
  }

  result = sanitizeUrlString(result);
  result = redactOtpSequences(result);

  return truncateString(result, options.maxLength ?? MAX_STRING_LENGTH);
}

function trimObjectEntries(
  entries: Array<[string, unknown]>,
): Array<[string, unknown]> {
  return entries.slice(0, MAX_OBJECT_KEYS);
}

export function sanitizeValue(
  value: unknown,
  options: {
    maxLength?: number;
    parentKey?: string;
    depth?: number;
  } = {},
): JsonLike {
  const { maxLength, parentKey, depth = 0 } = options;

  if (depth > MAX_RECURSION_DEPTH) {
    return REDACTED;
  }

  if (parentKey && shouldHashIdentifier(parentKey)) {
    return anonymizeIdentifier(value);
  }

  if (parentKey && shouldRedactKey(parentKey)) {
    return REDACTED;
  }

  if (typeof value === "string") {
    return sanitizeString(value, { maxLength });
  }

  if (value instanceof Date) {
    return value.toISOString();
  }

  if (
    typeof value === "object" &&
    value !== null &&
    "toDate" in value &&
    typeof (value as { toDate?: unknown }).toDate === "function"
  ) {
    try {
      return (value as { toDate: () => Date }).toDate().toISOString();
    } catch {
      return REDACTED;
    }
  }

  if (
    typeof value === "number" ||
    typeof value === "boolean" ||
    value === null
  ) {
    return value;
  }

  if (Array.isArray(value)) {
    return value.slice(0, MAX_ARRAY_ITEMS).map((item) =>
      sanitizeValue(item, {
        parentKey,
        depth: depth + 1,
      }),
    );
  }

  if (typeof value === "object") {
    const sanitized: Record<string, JsonLike> = {};
    for (const [key, nestedValue] of trimObjectEntries(Object.entries(value))) {
      sanitized[key] = sanitizeValue(nestedValue, {
        parentKey: key,
        depth: depth + 1,
      });
    }
    return sanitized;
  }

  return sanitizeString(String(value), { maxLength });
}

export interface SanitizedPayloadResult<T = unknown> {
  sanitized: T;
  byteSize: number;
  truncated: boolean;
}

function getJsonByteSize(value: unknown): number {
  return Buffer.byteLength(JSON.stringify(value), "utf8");
}

export function sanitizeMonitoringPayload(
  payload: unknown,
): SanitizedPayloadResult<Record<string, JsonLike>> {
  const source =
    payload && typeof payload === "object" && !Array.isArray(payload)
      ? (payload as Record<string, unknown>)
      : {};

  const sanitized = sanitizeValue(source) as Record<string, JsonLike>;

  if (typeof sanitized.message === "string") {
    sanitized.message = sanitizeString(sanitized.message, {
      maxLength: MAX_MESSAGE_LENGTH,
    });
  }

  if (typeof sanitized.errorType === "string") {
    sanitized.errorType = sanitizeString(sanitized.errorType, {
      maxLength: MAX_ERROR_TYPE_LENGTH,
    });
  }

  if (typeof sanitized.stackTrace === "string") {
    sanitized.stackTrace = sanitizeString(sanitized.stackTrace, {
      maxLength: MAX_STACKTRACE_LENGTH,
    });
  }

  const byteSize = getJsonByteSize(sanitized);

  return {
    sanitized,
    byteSize,
    truncated: byteSize !== getJsonByteSize(source),
  };
}

export function sanitizeMonitoringEvent(
  payload: unknown,
): SanitizedPayloadResult<Record<string, JsonLike>> {
  const result = sanitizeMonitoringPayload(payload);

  if (result.byteSize > MAX_EVENT_BYTES) {
    throw new Error(
      `Sanitized monitoring event exceeds maximum size of ${MAX_EVENT_BYTES} bytes`,
    );
  }

  return result;
}

export function sanitizeBatchPayload(
  payload: unknown,
): SanitizedPayloadResult<Record<string, JsonLike>> {
  const result = sanitizeMonitoringPayload(payload);

  if (result.byteSize > MAX_BATCH_BYTES) {
    throw new Error(
      `Sanitized monitoring batch exceeds maximum size of ${MAX_BATCH_BYTES} bytes`,
    );
  }

  return result;
}

export function sanitizeForLog<T = unknown>(value: T): T {
  return sanitizeValue(value) as T;
}
