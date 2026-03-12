import 'dart:async';

import 'package:app/app/app.dart';
import 'package:app/data/services/firebase_initializer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  unawaited(
    FirebaseInitializer.initialize().catchError((error, stackTrace) {
      debugPrint('Firebase initialization failed: $error');
    }),
  );
  runApp(
    ScreenUtilInit(
      designSize: const Size(360, 690),
      minTextAdapt: true,
      splitScreenMode: true,
      child: const MyApp(),
    ),
  );
}
