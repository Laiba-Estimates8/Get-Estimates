import { Request, Response, NextFunction } from 'express';
import { logger, logError } from '../utils/logger';

// Custom error class
export class AppError extends Error {
  constructor(
    public statusCode: number,
    public message: string,
    public details?: Record<string, any>
  ) {
    super(message);
    Object.setPrototypeOf(this, AppError.prototype);
  }
}

/**
 * Global error handler middleware
 */
export const errorHandler = (
  err: Error | AppError,
  req: Request,
  res: Response,
  next: NextFunction
) => {
  const isProduction = process.env.NODE_ENV === 'production';

  // Log error
  logError(err, {
    method: req.method,
    path: req.path,
    userId: req.user?.uid,
    deviceId: req.deviceId,
    ip: req.ip,
  });

  // Default error response
  let statusCode = 500;
  let errorMessage = 'Internal Server Error';
  let errorDetails: Record<string, any> | undefined;

  // Handle AppError
  if (err instanceof AppError) {
    statusCode = err.statusCode;
    errorMessage = err.message;
    errorDetails = err.details;
  }
  // Handle specific error types
  else if (err instanceof SyntaxError) {
    statusCode = 400;
    errorMessage = 'Invalid JSON in request body';
  }
  // Handle MongoDB errors
  else if (err.name === 'MongoError') {
    statusCode = 400;
    errorMessage = 'Database error';
  }
  // Handle Firestore errors
  else if (err.message?.includes('Firestore')) {
    statusCode = 503;
    errorMessage = 'Database service unavailable';
  }
  // Handle generic errors
  else if (err instanceof Error) {
    // In development, include error message
    if (!isProduction) {
      errorMessage = err.message;
    }
  }

  // Response
  const errorResponse = {
    error: 'Internal Server Error',
    message: errorMessage,
    ...(errorDetails && { details: errorDetails }),
    ...(process.env.NODE_ENV === 'development' && {
      stack: err.stack,
      type: err.name,
    }),
    timestamp: new Date().toISOString(),
  };

  // Send response
  res.status(statusCode).json(errorResponse);
};

/**
 * Async error wrapper
 * Wraps async route handlers to catch errors
 */
export const asyncHandler = (
  fn: (req: Request, res: Response, next: NextFunction) => Promise<any>
) => {
  return (req: Request, res: Response, next: NextFunction) => {
    Promise.resolve(fn(req, res, next)).catch(next);
  };
};

/**
 * Throw AppError
 */
export const throwError = (
  statusCode: number,
  message: string,
  details?: Record<string, any>
) => {
  throw new AppError(statusCode, message, details);
};
