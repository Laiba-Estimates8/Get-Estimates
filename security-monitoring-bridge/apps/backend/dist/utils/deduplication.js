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
exports.deduplicateError = deduplicateError;
exports.groupDuplicateErrors = groupDuplicateErrors;
const admin = __importStar(require("firebase-admin"));
const logger_1 = require("./logger");
const db = admin.firestore();
/**
 * Check if error is a duplicate of recent errors
 * Returns true if this is a duplicate
 */
async function deduplicateError(error) {
    try {
        // Generate hash from error signature
        const signature = generateErrorSignature(error);
        // Check for similar errors in the last 1 hour
        const oneHourAgo = new Date(Date.now() - 60 * 60 * 1000);
        const snapshot = await db
            .collection('errors')
            .where('errorType', '==', error.errorType)
            .where('message', '==', error.message)
            .where('userId', '==', error.userId || '')
            .where('createdAt', '>=', oneHourAgo)
            .limit(1)
            .get();
        const isDuplicate = !snapshot.empty;
        if (isDuplicate) {
            (0, logger_1.logInfo)('Duplicate error detected', {
                errorType: error.errorType,
                message: error.message,
                signature,
            });
        }
        return isDuplicate;
    }
    catch (err) {
        // If deduplication fails, don't block error reporting
        (0, logger_1.logInfo)('Deduplication check failed', { error: err });
        return false;
    }
}
/**
 * Generate unique signature for error
 */
function generateErrorSignature(error) {
    const parts = [
        error.errorType,
        error.message,
        extractErrorKey(error.stackTrace), // Extract relevant part of stack
        error.userId,
    ];
    return parts.join('|');
}
/**
 * Extract meaningful key from stack trace
 * (e.g., function name or file line)
 */
function extractErrorKey(stackTrace) {
    const lines = stackTrace.split('\n');
    // Get the second line which usually has the actual error location
    if (lines.length > 1) {
        return lines[1].trim();
    }
    return stackTrace.substring(0, 100);
}
/**
 * Merge duplicate errors into a single group
 */
async function groupDuplicateErrors() {
    try {
        // Find errors with same signature within 1 hour
        const snapshot = await db
            .collection('errors')
            .where('createdAt', '>=', new Date(Date.now() - 60 * 60 * 1000))
            .get();
        const errorGroups = new Map();
        for (const doc of snapshot.docs) {
            const error = doc.data();
            const signature = generateErrorSignature({
                message: error.message,
                errorType: error.errorType,
                stackTrace: error.stackTrace,
                userId: error.userId,
            });
            if (!errorGroups.has(signature)) {
                errorGroups.set(signature, []);
            }
            errorGroups.get(signature).push(doc.id);
        }
        // Update grouped errors
        const batch = db.batch();
        let updateCount = 0;
        for (const [signature, docIds] of errorGroups.entries()) {
            if (docIds.length > 1) {
                const mainDocId = docIds[0];
                for (let i = 1; i < docIds.length; i++) {
                    const docId = docIds[i];
                    batch.update(db.collection('errors').doc(docId), {
                        isDuplicate: true,
                        groupId: mainDocId,
                    });
                    updateCount++;
                }
            }
        }
        if (updateCount > 0) {
            await batch.commit();
            (0, logger_1.logInfo)('Errors grouped successfully', { groupCount: updateCount });
        }
    }
    catch (err) {
        (0, logger_1.logInfo)('Error grouping failed', { error: err });
    }
}
//# sourceMappingURL=deduplication.js.map