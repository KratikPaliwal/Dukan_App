import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import '../firebase_options.dart';

class FirebaseService {
  static bool _isInitialized = false;
  static Future<void>? _initFuture;

  static Future<void> ensureInitialized() async {
    if (_isInitialized) return;
    
    if (_initFuture != null) {
      await _initFuture;
      return;
    }

    _initFuture = _doInitialize();
    await _initFuture;
  }

  static Future<void> _doInitialize() async {
    if (Firebase.apps.isEmpty) {
      try {
        debugPrint("Firebase Service: Attempting initialization...");
        // On Android, try without options first (uses google-services.json automatically)
        await Firebase.initializeApp().timeout(const Duration(seconds: 30));
        _isInitialized = true;
        debugPrint("Firebase Service: Initialized successfully (Automatic).");
      } catch (e) {
        if (e.toString().contains('duplicate-app')) {
          _isInitialized = true;
          return;
        }
        debugPrint("Firebase Service: Automatic init failed, trying with manual options: $e");
        try {
          await Firebase.initializeApp(
            options: DefaultFirebaseOptions.currentPlatform,
          ).timeout(const Duration(seconds: 30));
          _isInitialized = true;
          debugPrint("Firebase Service: Initialized successfully (Manual).");
        } catch (e2) {
          if (e2.toString().contains('duplicate-app')) {
            _isInitialized = true;
            return;
          }
          debugPrint("Firebase Service: All initialization attempts failed: $e2");
          rethrow;
        }
      }
    } else {
      _isInitialized = true;
    }
  }
}
