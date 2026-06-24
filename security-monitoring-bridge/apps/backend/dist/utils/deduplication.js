"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.deduplicateError = deduplicateError;
exports.groupDuplicateErrors = groupDuplicateErrors;
const firebase_1 = require("./firebase");
const logger_1 = require("./logger");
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
        const snapshot = await (0, firebase_1.getDb)()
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
        const db = (0, firebase_1.getDb)();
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