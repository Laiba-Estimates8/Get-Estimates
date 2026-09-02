import { Router, Request, Response } from "express";
import { getDb } from "../utils/firebase";
import { isRedisConnected } from "../utils/redis";
import { logger } from "../utils/logger";

const router = Router();

/**
 * GET /health
 * Health check endpoint
 */
router.get("/", (_req: Request, res: Response) => {
  res.status(200).json({
    status: "ok",
    timestamp: new Date().toISOString(),
    uptime: process.uptime(),
  });
});

/**
 * GET /health/ready
 * Readiness probe for Kubernetes
 */
router.get("/ready", async (_req: Request, res: Response) => {
  try {
    await getDb().collection("_health").doc("ready").get();
    if (!(await isRedisConnected())) {
      throw new Error("Redis readiness check failed");
    }

    res
      .status(200)
      .json({ status: "ready", timestamp: new Date().toISOString() });
  } catch (error) {
    logger.warn("Readiness check failed", error);
    res
      .status(503)
      .json({ status: "not-ready", timestamp: new Date().toISOString() });
  }
});

/**
 * GET /health/live
 * Liveness probe for Kubernetes
 */
router.get("/live", (_req: Request, res: Response) => {
  res
    .status(200)
    .json({ status: "alive", timestamp: new Date().toISOString() });
});

export default router;
