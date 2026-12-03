import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Firebase configuration for project `homestay-713fb`.
///
/// Replace the `YOUR_*` placeholders with values from:
/// Firebase Console -> Project Settings -> Your Apps (`homestay-713fb`)
/// or run `flutterfire configure --project=homestay-713fb`.
class DefaultFirebaseOptions {
  static bool get isConfigured =>
      web.apiKey != 'YOUR_WEB_API_KEY' &&
      !web.apiKey.startsWith('YOUR_');

  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        return web;
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'YOUR_WEB_API_KEY',
    appId: 'YOUR_WEB_APP_ID',
    messagingSenderId: 'YOUR_MESSAGING_SENDER_ID',
    projectId: 'homestay-713fb',
    authDomain: 'homestay-713fb.firebaseapp.com',
    storageBucket: 'homestay-713fb.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'YOUR_ANDROID_API_KEY',
    appId: 'YOUR_ANDROID_APP_ID',
    messagingSenderId: 'YOUR_MESSAGING_SENDER_ID',
    projectId: 'homestay-713fb',
    storageBucket: 'homestay-713fb.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'YOUR_IOS_API_KEY',
    appId: 'YOUR_IOS_APP_ID',
    messagingSenderId: 'YOUR_MESSAGING_SENDER_ID',
    projectId: 'homestay-713fb',
    storageBucket: 'homestay-713fb.firebasestorage.app',
    iosBundleId: 'com.nakshatra.homestay',
  );
}
