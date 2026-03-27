import {
  addDoc,
  collection,
  getDocs,
  limit,
  orderBy,
  query,
  serverTimestamp,
} from "firebase/firestore";
import { db } from "./config";

export async function getLatestGalleryItems(maxItems = 12) {
  const q = query(
    collection(db, "inspiration_gallery"),
    orderBy("createdAt", "desc"),
    limit(maxItems),
  );
  const snapshot = await getDocs(q);
  return snapshot.docs.map((doc) => ({ id: doc.id, ...doc.data() }));
}

export async function submitSupportRequest({
  userId,
  title,
  message,
  participants = [],
}) {
  return addDoc(collection(db, "support_threads"), {
    customerId: userId,
    title,
    status: "open",
    participants: Array.from(new Set([userId, ...participants])),
    createdAt: serverTimestamp(),
    updatedAt: serverTimestamp(),
    latestMessage: message,
  });
}
