import { collection, limit, onSnapshot, orderBy, query } from 'firebase/firestore';
import { db } from './config';

export function watchMaterialPriceNotifications(onRows, onError) {
  return onSnapshot(query(collection(db, 'admin_price_notifications'), orderBy('createdAt', 'desc'), limit(30)),
    (snapshot) => onRows(snapshot.docs.map((row) => ({ ...row.data(), id: row.id }))), onError);
}
