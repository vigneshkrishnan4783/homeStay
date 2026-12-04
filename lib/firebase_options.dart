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
      !currentPlatform.apiKey.startsWith('YOUR_');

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
    apiKey: 'AIzaSyBwzknbH7SKkc68BJoZK7a-q2fikgxWWaM',
    appId: '1:166201673409:web:43b473e38e61f304bab640',
    messagingSenderId: '166201673409',
    projectId: 'homestay-713fb',
    authDomain: 'homestay-713fb.firebaseapp.com',
    storageBucket: 'homestay-713fb.firebasestorage.app',
    measurementId: 'G-EJH10YNKTC',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyChELlJTDsyfvwQ9y-ovHfSoEE3thOcKxE',
    appId: '1:166201673409:android:ab6a3d0a086ca7b3bab640',
    messagingSenderId: '166201673409',
    projectId: 'homestay-713fb',
    storageBucket: 'homestay-713fb.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'YOUR_IOS_API_KEY',
    appId: 'YOUR_IOS_APP_ID',
    messagingSenderId: '166201673409',
    projectId: 'homestay-713fb',
    storageBucket: 'homestay-713fb.firebasestorage.app',
    iosBundleId: 'com.nakshatra.homestay',
  );
}
