"use strict";
Object.defineProperty(exports, "__esModule", { value: true });
exports.getFirebaseAuth = exports.getDb = exports.ensureFirebaseInitialized = void 0;
const app_1 = require("firebase-admin/app");
const auth_1 = require("firebase-admin/auth");
const firestore_1 = require("firebase-admin/firestore");
const ensureFirebaseInitialized = () => {
    if (!(0, app_1.getApps)().length) {
        (0, app_1.initializeApp)();
    }
};
exports.ensureFirebaseInitialized = ensureFirebaseInitialized;
const getDb = () => {
    (0, exports.ensureFirebaseInitialized)();
    return (0, firestore_1.getFirestore)();
};
exports.getDb = getDb;
const getFirebaseAuth = () => {
    (0, exports.ensureFirebaseInitialized)();
    return (0, auth_1.getAuth)();
};
exports.getFirebaseAuth = getFirebaseAuth;
//# sourceMappingURL=firebase.js.map