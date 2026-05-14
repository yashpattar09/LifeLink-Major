// ============================================================
// lib/firebase_options.dart
// Firebase platform-specific configuration
// Generated from provided Firebase credentials
// ============================================================
// DO NOT modify this file manually — it should contain
// the exact values from your Firebase project settings.
// ============================================================

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Default [FirebaseOptions] for use with your Firebase apps.
///
/// Example:
/// ```dart
/// import 'firebase_options.dart';
/// // ...
/// await Firebase.initializeApp(
///   options: DefaultFirebaseOptions.currentPlatform,
/// );
/// ```
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError(
        'LifeLink does not support Web. Please use Android or iOS.',
      );
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for macOS.',
        );
      case TargetPlatform.windows:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for Windows.',
        );
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for Linux.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  /// Android Firebase configuration
  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyBnXAhRq5IlIgpGe9rFaDbOJYz4HhG1qZk',
    appId: '1:56154827817:android:7385d2807528c1de124038',
    messagingSenderId: '56154827817',
    projectId: 'lifelink-e7e3a',
    databaseURL: 'https://lifelink-e7e3a-default-rtdb.firebaseio.com',
    storageBucket: 'lifelink-e7e3a.firebasestorage.app',
  );

  /// iOS Firebase configuration
  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyBfK9PIolb-2wVDi5n67BlOYXEV4F1Qu24',
    appId: '1:56154827817:ios:71bfd1667ea70fd4124038',
    messagingSenderId: '56154827817',
    projectId: 'lifelink-e7e3a',
    databaseURL: 'https://lifelink-e7e3a-default-rtdb.firebaseio.com',
    storageBucket: 'lifelink-e7e3a.firebasestorage.app',
    iosBundleId: 'com.mycompany.lifelink',
  );
}
