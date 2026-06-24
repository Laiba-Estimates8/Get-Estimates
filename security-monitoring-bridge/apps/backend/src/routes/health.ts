import { Router, Request, Response } from 'express';
import { getFirestore } from 'firebase-admin/firestore';
import { isRedisConnected } from '../utils/redis';
import { logger } from '../utils/logger';

const router = Router();

/**
 * GET /health
 * Health check endpoint
 */
router.get('/', async (req: Request, res: Response) => {
  try {
    const checks = {
      status: 'ok',
      timestamp: new Date().toISOString(),
      uptime: process.uptime(),
      services: {
        firestore: false,
        redis: false,
      },
    };

    // Check Firestore
    try {
      const db = getFirestore();
      const doc = await db.collection('_health').doc('check').get();
      checks.services.firestore = true;
    } catch (error) {
      logger.warn('Firestore health check failed', error);
      checks.services.firestore = false;
    }

    // Check Redis
    try {
      checks.services.redis = await isRedisConnected();
    } catch (error) {
      logger.warn('Redis health check failed', error);
      checks.services.redis = false;
    }

    // If critical services are down, return 503
    const criticalServicesDown = !checks.services.firestore;

    const statusCode = criticalServicesDown ? 503 : 200;
    res.status(statusCode).json(checks);
  } catch (error) {
    logger.error('Health check failed:', error);
    res.status(503).json({
      status: 'error',
      message: 'Health check failed',
      timestamp: new Date().toISOString(),
    });
  }
});

/**
 * GET /health/ready
 * Readiness probe for Kubernetes
 */
router.get('/ready', async (req: Request, res: Response) => {
  try {
    // Check if all services are ready
    const db = getFirestore();
    await db.collection('_health').doc('ready').get();

    res.status(200).json({ status: 'ready' });
  } catch (error) {
    res.status(503).json({ status: 'not-ready' });
  }
});

/**
 * GET /health/live
 * Liveness probe for Kubernetes
 */
router.get('/live', (req: Request, res: Response) => {
  res.status(200).json({ status: 'alive' });
});

export default router;
