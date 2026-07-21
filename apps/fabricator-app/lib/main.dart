import 'package:app/bootstrap.dart';
import 'package:app/core/services/fabricator_notification_service.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  FirebaseMessaging.onBackgroundMessage(
    fabricatorFirebaseMessagingBackgroundHandler,
  );
  await bootstrap();
}
