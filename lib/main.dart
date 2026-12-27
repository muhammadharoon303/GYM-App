import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:gym_app/features/splash/screens/splash_screen.dart';
import 'package:gym_app/services/app_update_service.dart';
import 'firebase_options.dart';

final GlobalKey<NavigatorState> appNavigatorKey =
    GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const GYMApp());

  WidgetsBinding.instance.addPostFrameCallback((_) async {
    await AppUpdateService.initialize(
      navigatorKey: appNavigatorKey,
    );

    await Future.delayed(const Duration(seconds: 4));

    await AppUpdateService.checkForUpdate();
  });
}

class GYMApp extends StatelessWidget {
  const GYMApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: appNavigatorKey,
      debugShowCheckedModeBanner: false,
      home: const SplashScreen(),
    );
  }
}
// PureMove update notification test - version 1.0.2+3
