import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError('Web belum dikonfigurasi.');
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        throw UnsupportedError('DefaultFirebaseOptions are not supported for this platform.');
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSy...Isi_API_Key_Anda', // Anda bisa melihat ini di project settings Firebase
    appId: '1:1015622143004:android:c54d2406aa', // ID App Anda
    messagingSenderId: '1015622143004',
    projectId: 'uas-iot-aca18',
    databaseURL: 'https://uas-iot-aca18-default-rtdb.asia-southeast1.firebasedatabase.app/',
    storageBucket: 'uas-iot-aca18.appspot.com',
  );
}