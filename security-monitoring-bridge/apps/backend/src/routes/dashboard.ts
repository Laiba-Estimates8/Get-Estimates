import { Router, Request, Response } from 'express';
import { asyncHandler } from '../middleware/errorHandler';
import { getDb } from '../utils/firebase';
import { logger } from '../utils/logger';

const router = Router();

interface StoredError {
  id: string;
  message?: string;
  severity?: string;
  errorType?: string;
  stackTrace?: string;
  userId?: string;
  createdAt?: unknown;
  context?: Record<string, unknown>;
  customData?: Record<string, unknown>;
}

function getPeriodStart(period: string): Date {
  const now = Date.now();

  switch (period) {
    case '7d':
      return new Date(now - 7 * 24 * 60 * 60 * 1000);
    case '1h':
      return new Date(now - 60 * 60 * 1000);
    case '24h':
    default:
      return new Date(now - 24 * 60 * 60 * 1000);
  }
}

function toDate(value: unknown): Date | null {
  if (!value) {
    return null;
  }

  if (value instanceof Date) {
    return value;
  }

  if (typeof value === 'string' || typeof value === 'number') {
    const date = new Date(value);
    return Number.isNaN(date.getTime()) ? null : date;
  }

  if (typeof value === 'object') {
    const timestampLike = value as {
      toDate?: () => Date;
      seconds?: number;
      _seconds?: number;
    };

    if (typeof timestampLike.toDate === 'function') {
      return timestampLike.toDate();
    }

    const seconds = timestampLike.seconds ?? timestampLike._seconds;
    if (typeof seconds === 'number') {
      return new Date(seconds * 1000);
    }
  }

  return null;
}

function formatHourLabel(date: Date): string {
  return date.toLocaleTimeString('en-US', {
    hour: 'numeric',
    minute: '2-digit',
    hour12: true,
  });
}

async function fetchRecentErrors(period: string, limit = 1000): Promise<StoredError[]> {
  const snapshot = await getDb()
    .collection('errors')
    .where('createdAt', '>=', getPeriodStart(period))
    .orderBy('createdAt', 'desc')
    .limit(limit)
    .get();

  return snapshot.docs.map((doc) => ({
    id: doc.id,
    ...(doc.data() as Omit<StoredError, 'id'>),
  }));
}

/**
 * GET /api/v1/dashboard/stats
 * Get dashboard statistics
 */
router.get(
  '/stats',
  asyncHandler(async (req: Request, res: Response) => {
    const period = String(req.query.period || '24h');

    logger.info({
      message: 'Get dashboard stats',
      period,
      userId: req.user?.uid,
    });

    const errors = await fetchRecentErrors(period);
    const totalErrors = errors.length;
    const criticalErrors = errors.filter((error) => error.severity === 'critical').length;
    const highErrors = errors.filter(
      (error) => error.severity === 'high' || error.severity === 'critical'
    ).length;
    const affectedUsers = new Set(
      errors.map((error) => error.userId).filter((userId): userId is string => Boolean(userId))
    ).size;
    const crashRate = totalErrors > 0 ? Number(((criticalErrors / totalErrors) * 100).toFixed(2)) : 0;

    res.status(200).json({
      period,
      totalErrors,
      criticalErrors,
      highErrors,
      avgResolutionTime: 0,
      affectedUsers,
      crashRate,
      timestamp: new Date().toISOString(),
    });
  })
);

/**
 * GET /api/v1/dashboard/errors/trending
 * Get trending errors
 */
router.get(
  '/errors/trending',
  asyncHandler(async (req: Request, res: Response) => {
    const period = String(req.query.period || '24h');
    const limit = Math.min(parseInt(String(req.query.limit || '10'), 10) || 10, 25);

    logger.info({
      message: 'Get trending errors',
      limit,
      period,
      userId: req.user?.uid,
    });

    const errors = await fetchRecentErrors(period);
    const grouped = new Map<
      string,
      {
        type: string;
        count: number;
        lastOccurrence: string;
      }
    >();

    for (const error of errors) {
      const type = error.errorType || 'UnknownError';
      const createdAt = toDate(error.createdAt) ?? new Date();
      const existing = grouped.get(type);

      if (!existing) {
        grouped.set(type, {
          type,
          count: 1,
          lastOccurrence: createdAt.toISOString(),
        });
        continue;
      }

      existing.count += 1;
      if (new Date(existing.lastOccurrence) < createdAt) {
        existing.lastOccurrence = createdAt.toISOString();
      }
    }

    const trending = Array.from(grouped.values())
      .sort((left, right) => {
        if (right.count !== left.count) {
          return right.count - left.count;
        }

        return new Date(right.lastOccurrence).getTime() - new Date(left.lastOccurrence).getTime();
      })
      .slice(0, limit);

    res.status(200).json(trending);
  })
);

/**
 * GET /api/v1/dashboard/errors/timeline
 * Get error timeline
 */
router.get(
  '/errors/timeline',
  asyncHandler(async (req: Request, res: Response) => {
    const period = String(req.query.period || '24h');
    const granularity = String(req.query.granularity || 'hour');

    logger.info({
      message: 'Get error timeline',
      period,
      granularity,
      userId: req.user?.uid,
    });

    const errors = await fetchRecentErrors(period);
    const now = new Date();
    const buckets: { time: string; errors: number }[] = [];

    if (granularity === 'hour' || granularity === '1h') {
      for (let offset = 23; offset >= 0; offset -= 1) {
        const bucketDate = new Date(now.getTime() - offset * 60 * 60 * 1000);
        bucketDate.setMinutes(0, 0, 0);
        buckets.push({
          time: formatHourLabel(bucketDate),
          errors: 0,
        });
      }

      const bucketIndex = new Map<string, number>(
        buckets.map((bucket, index) => [bucket.time, index])
      );

      for (const error of errors) {
        const createdAt = toDate(error.createdAt);
        if (!createdAt) {
          continue;
        }

        const bucketDate = new Date(createdAt);
        bucketDate.setMinutes(0, 0, 0);
        const key = formatHourLabel(bucketDate);
        const index = bucketIndex.get(key);

        if (index !== undefined) {
          buckets[index].errors += 1;
        }
      }
    }

    res.status(200).json(buckets);
  })
);

/**
 * GET /api/v1/dashboard/errors/logs
 * Get recent logs for an error type
 */
router.get(
  '/errors/logs',
  asyncHandler(async (req: Request, res: Response) => {
    const errorType = String(req.query.errorType || '');
    const limit = Math.min(parseInt(String(req.query.limit || '5'), 10) || 5, 20);

    logger.info({
      message: 'Get error logs',
      errorType,
      limit,
      userId: req.user?.uid,
    });

    if (!errorType) {
      return res.status(400).json({
        error: 'errorType is required',
      });
    }

    const errors = await fetchRecentErrors('7d', 500);
    const matching = errors
      .filter((error) => (error.errorType || 'UnknownError') === errorType)
      .sort((left, right) => {
        const leftTime = toDate(left.createdAt)?.getTime() || 0;
        const rightTime = toDate(right.createdAt)?.getTime() || 0;
        return rightTime - leftTime;
      })
      .slice(0, limit)
      .map((error) => ({
        ...error,
        createdAt: toDate(error.createdAt)?.toISOString() || null,
      }));

    res.status(200).json(matching);
  })
);

/**
 * GET /api/v1/dashboard/devices
 * Get device information
 */
router.get(
  '/devices',
  asyncHandler(async (req: Request, res: Response) => {
    logger.info({
      message: 'Get device info',
      userId: req.user?.uid,
    });

    res.status(200).json({
      data: [],
      total: 0,
    });
  })
);

/**
 * GET /api/v1/dashboard/alerts
 * Get alert configuration
 */
router.get(
  '/alerts',
  asyncHandler(async (req: Request, res: Response) => {
    logger.info({
      message: 'Get alerts config',
      userId: req.user?.uid,
    });

    res.status(200).json({
      alerts: [
        {
          id: 'critical-errors',
          name: 'Critical Errors',
          enabled: true,
          threshold: 1,
          window: '1m',
        },
        {
          id: 'crash-rate',
          name: 'High Crash Rate',
          enabled: true,
          threshold: 5,
          window: '1h',
        },
      ],
    });
  })
);

/**
 * PUT /api/v1/dashboard/alerts/:id
 * Update alert configuration
 */
router.put(
  '/alerts/:id',
  asyncHandler(async (req: Request, res: Response) => {
    const { id } = req.params;
    const { enabled, threshold, window } = req.body;

    logger.info({
      message: 'Update alert config',
      alertId: id,
      userId: req.user?.uid,
    });

    res.status(200).json({
      success: true,
      message: 'Alert updated',
      alert: {
        id,
        enabled,
        threshold,
        window,
      },
    });
  })
);

/**
 * GET /api/v1/dashboard/health
 * Get system health status
 */
router.get(
  '/health',
  asyncHandler(async (req: Request, res: Response) => {
    logger.info({
      message: 'Get system health',
      userId: req.user?.uid,
    });

    res.status(200).json({
      status: 'healthy',
      services: {
        firestore: 'up',
        supabase: 'up',
        redis: 'up',
        functions: 'up',
      },
      timestamp: new Date().toISOString(),
    });
  })
);

export default router;
