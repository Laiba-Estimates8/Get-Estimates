import winston from "winston";
import { sanitizeForLog, sanitizeString } from "./monitoringSanitizer";

const logLevel = process.env.LOG_LEVEL || "info";
const nodeEnv = process.env.NODE_ENV || "development";

// Define log format
const logFormat = winston.format.combine(
  winston.format.timestamp({ format: "YYYY-MM-DD HH:mm:ss" }),
  winston.format.errors({ stack: true }),
  winston.format((info) => {
    const sanitized = sanitizeForLog(info) as Record<string, unknown>;
    if (typeof sanitized.message === "string") {
      sanitized.message = sanitizeString(sanitized.message);
    }
    Object.assign(info, sanitized);
    return info;
  })(),
  winston.format.printf(({ level, message, timestamp, ...meta }) => {
    // If message is an object, stringify it
    const msg = typeof message === "object" ? JSON.stringify(message) : message;
    const metaStr = Object.keys(meta).length
      ? JSON.stringify(meta, null, 2)
      : "";
    return `[${timestamp}] ${level.toUpperCase()}: ${msg} ${metaStr}`;
  }),
);

const transports: winston.transport[] = [
  new winston.transports.Console({
    format: winston.format.combine(winston.format.colorize(), logFormat),
  }),
];

if (nodeEnv !== "production") {
  transports.push(
    new winston.transports.File({
      filename: "logs/all.log",
      maxsize: 10485760,
      maxFiles: 5,
    }),
    new winston.transports.File({
      filename: "logs/error.log",
      level: "error",
      maxsize: 10485760,
      maxFiles: 5,
    }),
  );
}

// Create logger instance
export const logger = winston.createLogger({
  level: logLevel,
  format: logFormat,
  defaultMeta: { service: "monitoring-backend" },
  transports,
});

// Helper functions for structured logging
export const logError = (
  error: Error | unknown,
  context?: Record<string, any>,
) => {
  const errorData =
    error instanceof Error
      ? {
          message: error.message,
          stack: error.stack,
          name: error.name,
        }
      : { error };

  logger.error({
    ...errorData,
    ...(context && { context }),
  });
};

export const logInfo = (message: string, data?: Record<string, any>) => {
  logger.info({
    message,
    ...(data && { data }),
  });
};

export const logWarn = (message: string, data?: Record<string, any>) => {
  logger.warn({
    message,
    ...(data && { data }),
  });
};

export const logDebug = (message: string, data?: Record<string, any>) => {
  logger.debug({
    message,
    ...(data && { data }),
  });
};

// Log request/response details
export const logRequest = (
  method: string,
  path: string,
  statusCode: number,
  duration: number,
  userId?: string,
  deviceId?: string,
) => {
  logger.info({
    message: "HTTP Request",
    method,
    path,
    statusCode,
    duration,
    userId,
    deviceId,
  });
};
