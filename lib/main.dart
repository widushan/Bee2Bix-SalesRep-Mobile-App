import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/auth/auth_controller.dart';
import 'core/theme/bee2bix_theme.dart';
import 'screens/auth/login_screen.dart';
import 'screens/landing/landing_screen.dart';
import 'screens/shell/salesrep_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );

  final authController = AuthController();
  await authController.initialize();

  runApp(Bee2BixSalesRepApp(authController: authController));
}

class Bee2BixSalesRepApp extends StatelessWidget {
  const Bee2BixSalesRepApp({super.key, required this.authController});

  final AuthController authController;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Bee2Bix SalesRep',
      debugShowCheckedModeBanner: false,
      theme: Bee2BixTheme.lightTheme,
      home: AnimatedBuilder(
        animation: authController,
        builder: (context, _) {
          if (authController.initializing) {
            return const _BootSplash();
          }

          if (authController.isAuthenticated) {
            return SalesRepShell(authController: authController);
          }

          if (!authController.hasSeenLanding) {
            return LandingScreen(
              onGetStarted: authController.proceedFromLanding,
            );
          }

          return LoginScreen(
            authController: authController,
            onBackToLanding: authController.returnToLanding,
          );
        },
      ),
    );
  }
}

class _BootSplash extends StatelessWidget {
  const _BootSplash();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: BeeColors.navy,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              decoration: BoxDecoration(
                color: BeeColors.white,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Image.asset(
                'assets/images/bee2bix-logo.png',
                height: 44,
                fit: BoxFit.contain,
              ),
            ),
            const SizedBox(height: 18),
            const SizedBox(
              width: 26,
              height: 26,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: BeeColors.honey,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
