import { collection, doc, documentId, getDocs, limit, onSnapshot, orderBy, query, runTransaction, serverTimestamp, startAfter } from 'firebase/firestore';
import { auth, db } from './config';
import { isPushRecipient, professionalRecipientRoles, signupTime, validatePushNotification } from '../utils/pushNotifications';

export function watchPushDelivery(draft, onChange, onError) {
  const records = {};
  const stops = [...new Set(draft.recipients)].map((id) => onSnapshot(
    doc(db, 'notifications', `promotion_${draft.campaignId}_${id}`),
    (snapshot) => {
      records[id] = snapshot.exists() ? snapshot.data().pushDelivery || { status: 'pending' } : { status: 'pending' };
      onChange({ ...records });
    }, onError,
  ));
  return () => stops.forEach((stop) => stop());
}

export async function loadPushRecipients({ audience = 'homeowner' } = {}) {
  const recipients = [];
  let cursor;
  do {
    const snapshot = await getDocs(query(collection(db, 'users'), orderBy(documentId()), ...(cursor ? [startAfter(cursor)] : []), limit(400)));
    for (const item of snapshot.docs) {
      const data = item.data();
      if (isPushRecipient(data, audience)) recipients.push({
        id: item.id,
        name: data.fullName || data.name || data.displayName || data.businessName || (audience === 'professional' ? 'Professional' : 'Homeowner'),
        professionalRoles: professionalRecipientRoles(data),
        phone: data.phoneNumber || data.phone || '',
        signedUpAt: signupTime(data.createdAt) ?? signupTime(data.signupDate),
        hasDevice: (Array.isArray(data.fcmTokens) && data.fcmTokens.some((token) => typeof token === 'string' && token.trim())) || (typeof data.fcmToken === 'string' && Boolean(data.fcmToken.trim())),
      });
    }
    cursor = snapshot.size === 400 ? snapshot.docs.at(-1) : null;
  } while (cursor);
  return recipients;
}

// Stable IDs make a failed/uncertain submission safe to retry. Existing records
// are not rewritten, so read state and the create-trigger are preserved.
export async function queuePushNotifications({ campaignId, title, message, recipients, audience = 'homeowner' }, onProgress) {
  validatePushNotification(title, message, recipients);
  if (!['homeowner', 'professional'].includes(audience)) throw new Error('Choose a valid notification audience.');
  const uid = auth.currentUser?.uid;
  if (!uid) throw new Error('Sign in again before sending.');
  const unique = [...new Set(recipients)];
  for (let offset = 0; offset < unique.length; offset += 100) {
    const batch = unique.slice(offset, offset + 100);
    await runTransaction(db, async (transaction) => {
      const refs = batch.map((id) => doc(db, 'notifications', `promotion_${campaignId}_${id}`));
      const snapshots = await Promise.all(refs.map((ref) => transaction.get(ref)));
      snapshots.forEach((snapshot, index) => {
        if (!snapshot.exists()) transaction.set(refs[index], {
          targetUserId: batch[index], title: title.trim(), message: message.trim(), body: message.trim(),
          action: 'announcement', type: 'info', isRead: false,
          createdAt: serverTimestamp(), createdBy: uid, campaignId, audience,
        });
      });
    });
    onProgress?.(Math.min(offset + batch.length, unique.length));
  }
}
