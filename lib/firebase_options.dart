import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        throw UnsupportedError('Platform not supported');
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyAib4g9P6ebVmhbIXbJORT7oTakNZc4ubM',
    appId: '1:511860414140:web:4a445b089fc73d7a0062b9',
    messagingSenderId: '511860414140',
    projectId: 'my-chat-app-9fe32',
    authDomain: 'my-chat-app-9fe32.firebaseapp.com',
    storageBucket: 'my-chat-app-9fe32.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyAib4g9P6ebVmhbIXbJORT7oTakNZc4ubM',
    appId: '1:511860414140:android:4a445b089fc73d7a0062b9',
    messagingSenderId: '511860414140',
    projectId: 'my-chat-app-9fe32',
    storageBucket: 'my-chat-app-9fe32.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyAib4g9P6ebVmhbIXbJORT7oTakNZc4ubM',
    appId: '1:511860414140:ios:4a445b089fc73d7a0062b9',
    messagingSenderId: '511860414140',
    projectId: 'my-chat-app-9fe32',
    storageBucket: 'my-chat-app-9fe32.firebasestorage.app',
    iosBundleId: 'my.chat.app',
  );
}