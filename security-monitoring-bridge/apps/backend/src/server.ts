import express, { Application, Request, Response, NextFunction } from 'express';
import helmet from 'helmet';
import cors from 'cors';
import dotenv from 'dotenv';
import { createClient } from '@supabase/supabase-js';
import { createRedisClient } from './utils/redis';
import { ensureFirebaseInitialized, getDb } from './utils/firebase';
import { logger } from './utils/logger';
import { errorHandler } from './middleware/errorHandler';
import { requestValidator } from './middleware/validation';
import { rateLimiter } from './middleware/rateLimit';
import { authMiddleware } from './middleware/auth';
import { piiRedaction } from './middleware/piiRedaction';
import { securityMonitor } from './middleware/securityMonitor';
import errorRoutes from './routes/errors';
import dashboardRoutes from './routes/dashboard';
import securityProgramRoutes from './routes/securityProgram';
import healthRoutes from './routes/health';

// Load environment variables
dotenv.config({ path: '.env.local' });
dotenv.config();

const app: Application = express();
const PORT = process.env.PORT || 8080;
const NODE_ENV = process.env.NODE_ENV || 'development';

function validateRequiredEnvironment() {
  const required = ['MONITORING_SDK_API_KEY', 'MONITORING_DASHBOARD_API_KEY'];
  const missing = required.filter((name) => !process.env[name]?.trim());

  if (missing.length > 0) {
    logger.error({
      message: 'Missing required monitoring environment variables',
      missing,
    });
  }
}

validateRequiredEnvironment();

// Initialize Firebase Admin
ensureFirebaseInitialized();

// Initialize Supabase
const supabaseUrl = process.env.SUPABASE_URL;
const supabaseKey = process.env.SUPABASE_KEY;
const supabase = supabaseUrl && supabaseKey
  ? createClient(supabaseUrl, supabaseKey)
  : null;

if (!supabase) {
  logger.warn('SUPABASE_URL or SUPABASE_KEY not configured, Supabase functionality will be disabled');
}

// Initialize Redis
const redis = createRedisClient();

// ============================================================================
// MIDDLEWARE
// ============================================================================

// Security middleware
app.use(helmet());
app.use(cors({
  origin: process.env.ALLOWED_ORIGINS?.split(',') || ['http://localhost:3000'],
  credentials: true,
}));

// Body parser
app.use(express.json({ limit: '1mb' }));
app.use(express.urlencoded({ limit: '1mb', extended: true }));

// Request logging
app.use((req: Request, res: Response, next: NextFunction) => {
  const start = Date.now();

  res.on('finish', () => {
    const duration = Date.now() - start;
    logger.info({
      method: req.method,
      path: req.path,
      status: res.statusCode,
      duration: `${duration}ms`,
      ip: req.ip,
    });
  });

  next();
});

// Security monitoring (runs before rate limiting — always records events)
app.use(securityMonitor);

// Rate limiting
app.use('/api/', rateLimiter);

// Request validation
app.use('/api/', requestValidator);

// ============================================================================
// ROUTES
// ============================================================================

// Health check (no auth required)
app.use('/health', healthRoutes);

// Authentication for protected API routes
app.use('/api/', authMiddleware);

// PII redaction — strips sensitive data after auth so signature verification
// still runs against the raw client body.
app.use('/api/v1/errors/', piiRedaction);

// Dashboard endpoints
app.use('/api/v1/dashboard', dashboardRoutes);
app.use('/api/v1/dashboard/security-program', securityProgramRoutes);

// Error logging endpoints
app.use('/api/v1/errors', errorRoutes);

// ============================================================================
// 404 HANDLER
// ============================================================================

app.use((req: Request, res: Response) => {
  res.status(404).json({
    error: 'Not Found',
    message: `Route ${req.method} ${req.path} does not exist`,
    timestamp: new Date().toISOString(),
  });
});

// ============================================================================
// ERROR HANDLER
// ============================================================================

app.use(errorHandler);

// ============================================================================
// GRACEFUL SHUTDOWN
// ============================================================================

let server: any = null;

const gracefulShutdown = async (signal: string) => {
  logger.info(`Received ${signal}, starting graceful shutdown...`);

  if (server) {
      server.close(async () => {
        logger.info('HTTP server closed');

      // Close database connections if Firebase was initialized
      try {
        const db = getDb();
        await db.terminate();
        logger.info('Firestore connection closed');
      } catch (error) {
        logger.warn('Firestore termination skipped or failed', error);
      }

      // Close Redis connection
      await redis.quit();
      logger.info('Redis connection closed');

      // Exit process
      process.exit(0);
    });
  }
};

process.on('SIGTERM', () => gracefulShutdown('SIGTERM'));
process.on('SIGINT', () => gracefulShutdown('SIGINT'));

// ============================================================================
// SERVER START
// ============================================================================

export const startServer = (): Promise<void> => {
  return new Promise((resolve, reject) => {
    try {
      server = app.listen(PORT, () => {
        logger.info({
          message: 'Server started successfully',
          port: PORT,
          environment: NODE_ENV,
          timestamp: new Date().toISOString(),
        });
        resolve();
      });

      server.on('error', (error: any) => {
        logger.error('Server error:', error);
        reject(error);
      });
    } catch (error) {
      logger.error('Failed to start server:', error);
      reject(error);
    }
  });
};

// Start server if this is main module
if (require.main === module) {
  startServer().catch((error) => {
    logger.error('Fatal error:', error);
    process.exit(1);
  });
}

// Export app for testing
export default app;
export { supabase, redis };
