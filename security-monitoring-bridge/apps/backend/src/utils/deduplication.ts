import * as admin from 'firebase-admin';
import { getDb } from './firebase';
import { logInfo } from './logger';

interface ErrorReport {
  message: string;
  errorType: string;
  stackTrace: string;
  userId?: string;
}

/**
 * Check if error is a duplicate of recent errors
 * Returns true if this is a duplicate
 */
export async function deduplicateError(error: ErrorReport): Promise<boolean> {
  try {
    // Generate hash from error signature
    const signature = generateErrorSignature(error);

    // Check for similar errors in the last 1 hour
    const oneHourAgo = new Date(Date.now() - 60 * 60 * 1000);

    const snapshot = await getDb()
      .collection('errors')
      .where('errorType', '==', error.errorType)
      .where('message', '==', error.message)
      .where('userId', '==', error.userId || '')
      .where('createdAt', '>=', oneHourAgo)
      .limit(1)
      .get();

    const isDuplicate = !snapshot.empty;

    if (isDuplicate) {
      logInfo('Duplicate error detected', {
        errorType: error.errorType,
        message: error.message,
        signature,
      });
    }

    return isDuplicate;
  } catch (err) {
    // If deduplication fails, don't block error reporting
    logInfo('Deduplication check failed', { error: err });
    return false;
  }
}

/**
 * Generate unique signature for error
 */
function generateErrorSignature(error: ErrorReport): string {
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
function extractErrorKey(stackTrace: string): string {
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
export async function groupDuplicateErrors(): Promise<void> {
  try {
    // Find errors with same signature within 1 hour
    const db = getDb();
    const snapshot = await db
      .collection('errors')
      .where('createdAt', '>=', new Date(Date.now() - 60 * 60 * 1000))
      .get();

    const errorGroups = new Map<string, string[]>();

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
      errorGroups.get(signature)!.push(doc.id);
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
      logInfo('Errors grouped successfully', { groupCount: updateCount });
    }
  } catch (err) {
    logInfo('Error grouping failed', { error: err });
  }
}
