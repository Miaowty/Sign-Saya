import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'core/theme/app_theme.dart';
import 'providers/progress_controller.dart';
import 'screens/main_navigation_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );

  final progressController = ProgressController();
  await progressController.init();

  runApp(SignSayaApp(progressController: progressController));
}

class SignSayaApp extends StatelessWidget {
  final ProgressController progressController;

  const SignSayaApp({
    super.key,
    required this.progressController,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sign Saya',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: MainNavigationScreen(progressController: progressController),
    );
  }
}
