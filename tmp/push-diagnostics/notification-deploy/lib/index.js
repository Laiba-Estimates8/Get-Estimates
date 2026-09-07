const admin = require('firebase-admin');
admin.initializeApp();
exports.sendPushOnNotificationCreate = require('./notification_push').sendPushOnNotificationCreate;
