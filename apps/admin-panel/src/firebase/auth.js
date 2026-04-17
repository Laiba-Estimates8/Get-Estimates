import {
  onAuthStateChanged,
  signInWithEmailAndPassword,
  signOut,
} from "firebase/auth";
import { doc, getDoc, serverTimestamp, setDoc } from "firebase/firestore";
import { auth, db } from "./config";

const DEMO_USER_KEY = "adminPanelDemoUser";
const DEMO_IDENTIFIER = "Admin";
const DEMO_PASSWORD = "Admin";
export const DEMO_ADMIN_UID = "demo-admin";

export const demoUser = {
  uid: DEMO_ADMIN_UID,
  email: "admin@local.demo",
  displayName: "Admin",
};

export function isDemoAdminUser(user) {
  return Boolean(user?.uid === DEMO_ADMIN_UID);
}

/** Ensures Firestore users/{uid} has role admin|super_admin|support so app_config rules pass. */
export async function ensureAdminUserProfile(user) {
  if (!user?.uid) return;
  const userRef = doc(db, "users", user.uid);
  const snap = await getDoc(userRef);
  const currentRole = snap.exists() ? snap.data()?.role : null;
  const resolvedRole =
    currentRole === "admin" ||
    currentRole === "super_admin" ||
    currentRole === "support" ||
    currentRole === "social_reporter"
      ? currentRole
      : "admin";

  await setDoc(
    userRef,
    {
      uid: user.uid,
      email: user.email ?? "",
      displayName: user.displayName ?? "",
      role: resolvedRole,
      updatedAt: serverTimestamp(),
      ...(snap.exists() ? {} : { createdAt: serverTimestamp() }),
    },
    { merge: true }
  );
}

export function watchAuth(handler) {
  function resolveAuth(firebaseUser) {
    if (firebaseUser) {
      handler(firebaseUser);
      return;
    }

    const hasDemoSession =
      typeof window !== "undefined" && window.localStorage.getItem(DEMO_USER_KEY) === "1";
    handler(hasDemoSession ? demoUser : null);
  }

  const unsubscribe = onAuthStateChanged(auth, (firebaseUser) => {
    void (async () => {
      if (firebaseUser) {
        try {
          await ensureAdminUserProfile(firebaseUser);
        } catch (err) {
          console.error("[admin] ensureAdminUserProfile failed", err);
        }
      }
      resolveAuth(firebaseUser);
    })();
  });

  const onStorageChange = () => {
    resolveAuth(auth.currentUser);
  };

  if (typeof window !== "undefined") {
    window.addEventListener("storage", onStorageChange);
  }

  return () => {
    unsubscribe();
    if (typeof window !== "undefined") {
      window.removeEventListener("storage", onStorageChange);
    }
  };
}

export async function adminSignIn(identifier, password) {
  const allowDemo =
    (typeof import.meta !== "undefined" && import.meta?.env?.DEV) ||
    String(import.meta?.env?.VITE_ALLOW_DEMO_ADMIN ?? "") === "1";

  if (identifier === DEMO_IDENTIFIER && password === DEMO_PASSWORD) {
    if (!allowDemo) {
      throw new Error(
        "Demo login is disabled. Please sign in with your real Firebase admin email and password.",
      );
    }
    if (typeof window !== "undefined") {
      window.localStorage.setItem(DEMO_USER_KEY, "1");
      window.dispatchEvent(new Event("storage"));
    }
    return { user: demoUser };
  }

  const credential = await signInWithEmailAndPassword(auth, identifier, password);
  await ensureAdminUserProfile(credential.user);
  return credential;
}

export async function adminSignOut() {
  if (typeof window !== "undefined") {
    window.localStorage.removeItem(DEMO_USER_KEY);
    window.dispatchEvent(new Event("storage"));
  }

  if (auth.currentUser) {
    return signOut(auth);
  }

  return Promise.resolve();
}
