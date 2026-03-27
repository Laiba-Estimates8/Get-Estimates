import {
  createUserWithEmailAndPassword,
  onAuthStateChanged,
  signInWithEmailAndPassword,
  signOut,
} from "firebase/auth";
import { auth } from "./config";

export function watchAuth(handler) {
  return onAuthStateChanged(auth, handler);
}

export function websiteSignUp(email, password) {
  return createUserWithEmailAndPassword(auth, email, password);
}

export function websiteSignIn(email, password) {
  return signInWithEmailAndPassword(auth, email, password);
}

export function websiteSignOut() {
  return signOut(auth);
}
