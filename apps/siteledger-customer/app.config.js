const base = require('./app.json').expo;
const fs = require('node:fs');
const path = require('node:path');
const withAndroidMapsApiKey = require('./plugins/withAndroidMapsApiKey');

const plugins = [...(base.plugins ?? [])];
const androidFirebaseFile = './firebase/android/google-services.json';
const iosFirebaseFile = './firebase/ios/GoogleService-Info.plist';
const hasAndroidFirebase = fs.existsSync(path.join(__dirname, androidFirebaseFile));
const hasIosFirebase = fs.existsSync(path.join(__dirname, iosFirebaseFile));
const firebaseConfigured = hasAndroidFirebase || hasIosFirebase;

if (hasAndroidFirebase) base.android = { ...base.android, googleServicesFile: androidFirebaseFile };
if (hasIosFirebase) base.ios = { ...base.ios, googleServicesFile: iosFirebaseFile };
if (firebaseConfigured) {
  plugins.push('@react-native-firebase/app');
  plugins.push('@react-native-firebase/auth');
  plugins.push('@react-native-firebase/app-check');
}
if (process.env.GOOGLE_MAPS_ANDROID_API_KEY) {
  plugins.push([withAndroidMapsApiKey, { apiKey: process.env.GOOGLE_MAPS_ANDROID_API_KEY }]);
}

module.exports = { expo: { ...base, plugins } };
