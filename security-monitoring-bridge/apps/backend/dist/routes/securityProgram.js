"use strict";
var __createBinding = (this && this.__createBinding) || (Object.create ? (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    var desc = Object.getOwnPropertyDescriptor(m, k);
    if (!desc || ("get" in desc ? !m.__esModule : desc.writable || desc.configurable)) {
      desc = { enumerable: true, get: function() { return m[k]; } };
    }
    Object.defineProperty(o, k2, desc);
}) : (function(o, m, k, k2) {
    if (k2 === undefined) k2 = k;
    o[k2] = m[k];
}));
var __setModuleDefault = (this && this.__setModuleDefault) || (Object.create ? (function(o, v) {
    Object.defineProperty(o, "default", { enumerable: true, value: v });
}) : function(o, v) {
    o["default"] = v;
});
var __importStar = (this && this.__importStar) || (function () {
    var ownKeys = function(o) {
        ownKeys = Object.getOwnPropertyNames || function (o) {
            var ar = [];
            for (var k in o) if (Object.prototype.hasOwnProperty.call(o, k)) ar[ar.length] = k;
            return ar;
        };
        return ownKeys(o);
    };
    return function (mod) {
        if (mod && mod.__esModule) return mod;
        var result = {};
        if (mod != null) for (var k = ownKeys(mod), i = 0; i < k.length; i++) if (k[i] !== "default") __createBinding(result, mod, k[i]);
        __setModuleDefault(result, mod);
        return result;
    };
})();
Object.defineProperty(exports, "__esModule", { value: true });
const express_1 = require("express");
const admin = __importStar(require("firebase-admin"));
const errorHandler_1 = require("../middleware/errorHandler");
const firebase_1 = require("../utils/firebase");
const logger_1 = require("../utils/logger");
const router = (0, express_1.Router)();
const SECURITY_PROGRAM_COLLECTION = 'security_program';
const DEFAULT_SECURITY_PROGRAM = [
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
async function loadSecurityProgramItems() {
    const snapshot = await (0, firebase_1.getDb)().collection(SECURITY_PROGRAM_COLLECTION).get();
    const overrides = new Map();
    snapshot.docs.forEach((doc) => {
        overrides.set(doc.id, doc.data());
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
            description: typeof override.description === 'string' ? override.description : item.description,
            phase: typeof override.phase === 'string' ? override.phase : item.phase,
            status: override.status === 'completed' || override.status === 'in_progress' || override.status === 'manual'
                ? override.status
                : item.status,
            done: typeof override.done === 'boolean' ? override.done : item.done,
            manual: typeof override.manual === 'boolean' ? override.manual : item.manual,
            updatedAt: typeof override.updatedAt === 'string'
                ? override.updatedAt
                : item.updatedAt,
            evidence: typeof override.evidence === 'string' ? override.evidence : item.evidence,
        };
    });
}
function computeResponse(items) {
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
router.get('/', (0, errorHandler_1.asyncHandler)(async (_req, res) => {
    logger_1.logger.info({
        message: 'Get security program status',
    });
    const items = await loadSecurityProgramItems();
    res.status(200).json(computeResponse(items));
}));
/**
 * PATCH /api/v1/dashboard/security-program/:id
 * Update one security control status
 */
router.patch('/:id', (0, errorHandler_1.asyncHandler)(async (req, res) => {
    const { id } = req.params;
    const { done, manual, evidence, status } = req.body;
    const item = DEFAULT_SECURITY_PROGRAM.find((entry) => entry.id === id);
    if (!item) {
        return res.status(404).json({
            error: 'Security control not found',
        });
    }
    const updatedItem = {
        ...item,
        done: typeof done === 'boolean' ? done : item.done,
        manual: typeof manual === 'boolean' ? manual : item.manual,
        status: status === 'completed' || status === 'in_progress' || status === 'manual'
            ? status
            : item.status,
        evidence: typeof evidence === 'string' ? evidence : item.evidence,
        updatedAt: new Date().toISOString(),
    };
    await (0, firebase_1.getDb)().collection('security_program').doc(id).set({
        ...updatedItem,
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    }, { merge: true });
    logger_1.logger.info({
        message: 'Security control updated',
        controlId: id,
    });
    const items = await loadSecurityProgramItems();
    const mergedItems = items.map((entry) => (entry.id === id ? updatedItem : entry));
    res.status(200).json(computeResponse(mergedItems));
}));
exports.default = router;
//# sourceMappingURL=securityProgram.js.map