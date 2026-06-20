import { getApps, initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { getFirestore } from 'firebase-admin/firestore';

export const ensureFirebaseInitialized = () => {
  if (!getApps().length) {
    initializeApp();
  }
};

export const getDb = () => {
  ensureFirebaseInitialized();
  return getFirestore();
};

export const getFirebaseAuth = () => {
  ensureFirebaseInitialized();
  return getAuth();
};
