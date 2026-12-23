import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Firebase configuration synced with tactile-tide-fm2sj (bloomcheck-db).
/// For native Android/iOS builds, run `flutterfire configure` to populate
/// platform-specific appIds alongside these web defaults.
class DefaultFirebaseOptions {
  static const String firestoreDatabaseId = 'bloomcheck-db';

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
    apiKey: 'AIzaSyCDYg5emW4JE7A5RrP42-C2TM0Sk5mhwes',
    appId: '1:1074920064322:web:245daea598113ad07574db',
    messagingSenderId: '1074920064322',
    projectId: 'tactile-tide-fm2sj',
    authDomain: 'tactile-tide-fm2sj.firebaseapp.com',
    storageBucket: 'tactile-tide-fm2sj.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyCDYg5emW4JE7A5RrP42-C2TM0Sk5mhwes',
    appId: '1:1074920064322:web:245daea598113ad07574db',
    messagingSenderId: '1074920064322',
    projectId: 'tactile-tide-fm2sj',
    storageBucket: 'tactile-tide-fm2sj.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyCDYg5emW4JE7A5RrP42-C2TM0Sk5mhwes',
    appId: '1:1074920064322:web:245daea598113ad07574db',
    messagingSenderId: '1074920064322',
    projectId: 'tactile-tide-fm2sj',
    storageBucket: 'tactile-tide-fm2sj.firebasestorage.app',
    iosBundleId: 'com.bloomcheck.bloomcheckMobile',
  );
}
