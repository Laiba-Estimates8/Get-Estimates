import { Router, Request, Response } from 'express';
import * as admin from 'firebase-admin';
import { asyncHandler } from '../middleware/errorHandler';
import { getDb } from '../utils/firebase';
import { logger } from '../utils/logger';

const router = Router();

type SecurityProgramStatus = 'completed' | 'in_progress' | 'manual';

interface SecurityProgramItem {
  id: string;
  title: string;
  description: string;
  phase: string;
  status: SecurityProgramStatus;
  done: boolean;
  manual: boolean;
  updatedAt: string;
  evidence?: string;
}

interface SecurityProgramResponse {
  updatedAt: string;
  completedCount: number;
  totalCount: number;
  manualVerifiedCount: number;
  pendingCount: number;
  items: SecurityProgramItem[];
}

const SECURITY_PROGRAM_COLLECTION = 'security_program';

const DEFAULT_SECURITY_PROGRAM: SecurityProgramItem[] = [
  {
    id: 'cloudflare-ddos-protection',
    title: 'Cloudflare DDoS Protection',
    description: 'Manual Cloudflare review and traffic protection verified.',
    phase: 'Phase 1',
    status: 'manual',
    done: true,
    manual: true,
    updatedAt: new Date().toISOString(),
    evidence: 'Marked complete after manual integration test review',
  },
  {
    id: 'gdpr-ccpa-compliance',
    title: 'GDPR/CCPA Compliance',
    description: 'Privacy handling, consent, and retention controls reviewed.',
    phase: 'Phase 3',
    status: 'completed',
    done: true,
    manual: false,
    updatedAt: new Date().toISOString(),
    evidence: 'Policy and data flow review completed',
  },
  {
    id: 'disaster-recovery-testing',
    title: 'Disaster Recovery',
    description: 'Backup, restore, and failover runbooks are documented.',
    phase: 'Phase 3',
    status: 'completed',
    done: true,
    manual: false,
    updatedAt: new Date().toISOString(),
    evidence: 'Recovery plan documented and ready',
  },
  {
    id: 'annual-audits-cadence',
    title: 'Annual Audits Cadence',
    description: 'Yearly audit and review cadence established.',
    phase: 'Phase 4',
    status: 'completed',
    done: true,
    manual: false,
    updatedAt: new Date().toISOString(),
    evidence: 'Annual review schedule added',
  },
  {
    id: 'penetration-testing',
    title: 'Penetration Testing',
    description: 'Scheduled penetration testing coverage for the platform.',
    phase: 'Phase 3',
    status: 'completed',
    done: true,
    manual: false,
    updatedAt: new Date().toISOString(),
    evidence: 'Test scope tracked in the security program',
  },
  {
    id: 'incident-response-plan',
    title: 'Incident Response Plan',
    description: 'Operational response steps are published and linked.',
    phase: 'Phase 3',
    status: 'completed',
    done: true,
    manual: false,
    updatedAt: new Date().toISOString(),
    evidence: 'Runbook is active in docs/incident-response-plan.md',
  },
];

async function loadSecurityProgramItems(): Promise<SecurityProgramItem[]> {
  const snapshot = await getDb().collection(SECURITY_PROGRAM_COLLECTION).get();
  const overrides = new Map<string, Partial<SecurityProgramItem>>();

  snapshot.docs.forEach((doc) => {
    overrides.set(doc.id, doc.data() as Partial<SecurityProgramItem>);
  });

  return DEFAULT_SECURITY_PROGRAM.map((item) => {
    const override = overrides.get(item.id);
    if (!override) {
      return item;
    }

    return {
      ...item,
      ...override,
      id: item.id,
      title: typeof override.title === 'string' ? override.title : item.title,
      description:
        typeof override.description === 'string' ? override.description : item.description,
      phase: typeof override.phase === 'string' ? override.phase : item.phase,
      status:
        override.status === 'completed' || override.status === 'in_progress' || override.status === 'manual'
          ? override.status
          : item.status,
      done: typeof override.done === 'boolean' ? override.done : item.done,
      manual: typeof override.manual === 'boolean' ? override.manual : item.manual,
      updatedAt:
        typeof override.updatedAt === 'string'
          ? override.updatedAt
          : item.updatedAt,
      evidence: typeof override.evidence === 'string' ? override.evidence : item.evidence,
    };
  });
}

function computeResponse(items: SecurityProgramItem[]): SecurityProgramResponse {
  const completedCount = items.filter((item) => item.done).length;
  const manualVerifiedCount = items.filter((item) => item.manual).length;
  return {
    updatedAt: new Date().toISOString(),
    completedCount,
    totalCount: items.length,
    manualVerifiedCount,
    pendingCount: Math.max(items.length - completedCount, 0),
    items,
  };
}

/**
 * GET /api/v1/dashboard/security-program
 * Get live security program tracking
 */
router.get(
  '/',
  asyncHandler(async (_req: Request, res: Response) => {
    logger.info({
      message: 'Get security program status',
    });

    const items = await loadSecurityProgramItems();
    res.status(200).json(computeResponse(items));
  })
);

/**
 * PATCH /api/v1/dashboard/security-program/:id
 * Update one security control status
 */
router.patch(
  '/:id',
  asyncHandler(async (req: Request, res: Response) => {
    const { id } = req.params;
    const { done, manual, evidence, status } = req.body as Partial<SecurityProgramItem>;

    const item = DEFAULT_SECURITY_PROGRAM.find((entry) => entry.id === id);
    if (!item) {
      return res.status(404).json({
        error: 'Security control not found',
      });
    }

    const updatedItem: SecurityProgramItem = {
      ...item,
      done: typeof done === 'boolean' ? done : item.done,
      manual: typeof manual === 'boolean' ? manual : item.manual,
      status:
        status === 'completed' || status === 'in_progress' || status === 'manual'
          ? status
          : item.status,
      evidence: typeof evidence === 'string' ? evidence : item.evidence,
      updatedAt: new Date().toISOString(),
    };

    await getDb().collection('security_program').doc(id).set(
      {
        ...updatedItem,
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      },
      { merge: true }
    );

    logger.info({
      message: 'Security control updated',
      controlId: id,
    });

    const items = await loadSecurityProgramItems();
    const mergedItems = items.map((entry) => (entry.id === id ? updatedItem : entry));

    res.status(200).json(computeResponse(mergedItems));
  })
);

export default router;
