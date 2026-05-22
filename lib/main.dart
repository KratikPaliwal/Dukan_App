import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/language_provider.dart';
import 'theme/app_theme.dart';
import 'screens/splash_screen.dart';
import 'services/firebase_service.dart' as fs;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  debugPrint("App starting...");
  
  try {
    // Delegate initialization to our dedicated service
    await fs.FirebaseService.ensureInitialized();
    debugPrint("Firebase initialized successfully.");
  } catch (e) {
    debugPrint("Firebase initialization failed: $e");
    // We continue anyway, screens will handle missing Firebase gracefully
  }
  
  runApp(
    ChangeNotifierProvider(
      create: (_) => LanguageProvider(),
      child: const DukanApp(),
    ),
  );
}

class DukanApp extends StatelessWidget {
  const DukanApp({super.key});

  @override
  Widget build(BuildContext context) {
    final languageProvider = Provider.of<LanguageProvider>(context);
    
    return MaterialApp(
      title: 'Paliwal Doodh Dairy',
      debugShowCheckedModeBanner: false,
      locale: languageProvider.locale,
      theme: AppTheme.themeData,
      home: const SplashScreen(),
    );
  }
}
