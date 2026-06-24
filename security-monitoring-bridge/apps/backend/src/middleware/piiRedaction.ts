import { Request, Response, NextFunction } from 'express';

// PII patterns to redact
const PII_PATTERNS: Array<{ pattern: RegExp; replacement: string }> = [
  // Phone numbers (Pakistani + international)
  { pattern: /(\+92|0092|0)[\s-]?[0-9]{3}[\s-]?[0-9]{7}/g, replacement: '[PHONE]' },
  { pattern: /\+?[\d\s\-().]{10,15}/g, replacement: '[PHONE]' },
  // Email addresses
  { pattern: /[a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,}/g, replacement: '[EMAIL]' },
  // Credit card numbers
  { pattern: /\b(?:\d[ -]?){13,16}\b/g, replacement: '[CARD]' },
  // Pakistani CNICs
  { pattern: /\b\d{5}-\d{7}-\d{1}\b/g, replacement: '[CNIC]' },
  // IPv4 addresses (preserve class)
  { pattern: /\b(?:\d{1,3}\.){3}\d{1,3}\b/g, replacement: '[IP]' },
  // JWT tokens
  { pattern: /eyJ[A-Za-z0-9_\-]+\.[A-Za-z0-9_\-]+\.[A-Za-z0-9_\-]+/g, replacement: '[TOKEN]' },
  // Password-like key=value pairs
  { pattern: /("password"|"passwd"|"secret"|"token"|"api_key"|"apiKey")\s*:\s*"[^"]+"/gi, replacement: '"$1":"[REDACTED]"' },
];

const SENSITIVE_FIELDS = new Set([
  'password', 'passwd', 'secret', 'token', 'apiKey', 'api_key',
  'creditCard', 'card_number', 'cvv', 'pin', 'ssn', 'cnic',
  'phoneNumber', 'phone', 'email', 'address', 'location',
]);

function redactString(value: string): string {
  let result = value;
  for (const { pattern, replacement } of PII_PATTERNS) {
    result = result.replace(pattern, replacement);
  }
  return result;
}

function redactObject(obj: unknown, depth = 0): unknown {
  if (depth > 10) return obj; // prevent infinite recursion
  if (typeof obj === 'string') return redactString(obj);
  if (typeof obj !== 'object' || obj === null) return obj;
  if (Array.isArray(obj)) return obj.map((item) => redactObject(item, depth + 1));

  const result: Record<string, unknown> = {};
  for (const [key, value] of Object.entries(obj as Record<string, unknown>)) {
    if (SENSITIVE_FIELDS.has(key.toLowerCase())) {
      result[key] = '[REDACTED]';
    } else {
      result[key] = redactObject(value, depth + 1);
    }
  }
  return result;
}

/**
 * PII Redaction Middleware — strips sensitive data from incoming error reports
 * before they are stored in Firestore.
 */
export const piiRedaction = (req: Request, _res: Response, next: NextFunction) => {
  if (req.body) {
    // Redact error message and stack trace
    if (req.body.message && typeof req.body.message === 'string') {
      req.body.message = redactString(req.body.message);
    }
    if (req.body.stackTrace && typeof req.body.stackTrace === 'string') {
      req.body.stackTrace = redactString(req.body.stackTrace);
    }
    // Redact context object and customData
    if (req.body.context) {
      req.body.context = redactObject(req.body.context);
    }
    if (req.body.customData) {
      req.body.customData = redactObject(req.body.customData);
    }
    // Redact batch errors
    if (Array.isArray(req.body.errors)) {
      req.body.errors = req.body.errors.map((e: unknown) => redactObject(e));
    }
  }
  next();
};

export { redactString, redactObject };
