// Generated from android/app/google-services.json and ios/Runner/GoogleService-Info.plist.
// Re-run `dart pub global run flutterfire_cli:flutterfire configure` if you add Web or new apps.

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Default [FirebaseOptions] for use with [Firebase.initializeApp].
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError(
        'Web: register a Web app in Firebase Console, then run '
        '`dart pub global run flutterfire_cli:flutterfire configure` '
        'and replace lib/firebase_options.dart.',
      );
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.windows:
      case TargetPlatform.linux:
        return android;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not configured for this platform.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyDnfuHkMgmMcaR1DXJcW2THKMBzszPcKcE',
    appId: '1:261051361665:android:f9fe140b470c4ae0a96080',
    messagingSenderId: '261051361665',
    projectId: 'ghostime',
    storageBucket: 'ghostime.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyA5AiyAlov5gM6fXiAxYSe_sHJHrCw_IS4',
    appId: '1:261051361665:ios:5e200574aca61f28a96080',
    messagingSenderId: '261051361665',
    projectId: 'ghostime',
    storageBucket: 'ghostime.firebasestorage.app',
    iosBundleId: 'com.vsevo.brianapp',
  );

  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyA5AiyAlov5gM6fXiAxYSe_sHJHrCw_IS4',
    appId: '1:261051361665:ios:5e200574aca61f28a96080',
    messagingSenderId: '261051361665',
    projectId: 'ghostime',
    storageBucket: 'ghostime.firebasestorage.app',
    iosBundleId: 'com.vsevo.brianapp',
  );
}
