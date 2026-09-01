import { getApps, initializeApp } from "firebase-admin/app";
import { getAuth } from "firebase-admin/auth";
import { getFirestore } from "firebase-admin/firestore";
import { logger } from "./logger";

export const ensureFirebaseInitialized = () => {
  if (!getApps().length) {
    try {
      initializeApp();
    } catch (error) {
      logger.error("Firebase Admin initialization failed", {
        error: error instanceof Error ? error.message : String(error),
      });
      throw error;
    }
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
