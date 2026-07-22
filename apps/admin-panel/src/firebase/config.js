import { initializeApp } from "firebase/app";
import { getAnalytics, isSupported } from "firebase/analytics";
import { getAuth } from "firebase/auth";
import { getFirestore } from "firebase/firestore";
import { getFunctions } from "firebase/functions";
import { getStorage } from "firebase/storage";

const firebaseConfig = {
  apiKey:
    import.meta.env.VITE_FIREBASE_API_KEY ?? "AIzaSyBXZGXWJgIvpFjNcbnLi0WOICQGdgzXJgM",
  authDomain:
    import.meta.env.VITE_FIREBASE_AUTH_DOMAIN ?? "get-estimates-pk.firebaseapp.com",
  projectId: import.meta.env.VITE_FIREBASE_PROJECT_ID ?? "get-estimates-pk",
  storageBucket:
    // Firebase Storage bucket name (not the public domain).
    import.meta.env.VITE_FIREBASE_STORAGE_BUCKET ?? "get-estimates-pk.firebasestorage.app",
  messagingSenderId:
    import.meta.env.VITE_FIREBASE_MESSAGING_SENDER_ID ?? "420021739984",
  appId:
    import.meta.env.VITE_FIREBASE_APP_ID ?? "1:420021739984:web:01f0fb886036a1501a99d5",
  measurementId:
    import.meta.env.VITE_FIREBASE_MEASUREMENT_ID ?? "G-PKBD2YFGEC",
};

const app = initializeApp(firebaseConfig);
export let analytics = null;

export const firebaseApp = app;
export const resolvedFirebaseConfig = firebaseConfig;

if (typeof window !== "undefined") {
  isSupported()
    .then((supported) => {
      if (supported) {
        analytics = getAnalytics(app);
      }
    })
    .catch(() => {
      analytics = null;
    });
}

export const auth = getAuth(app);
export const db = getFirestore(app);
export const functions = getFunctions(app);
// Be explicit about bucket to avoid env/bucket mismatches.
export const storage = getStorage(app, `gs://${firebaseConfig.storageBucket}`);
