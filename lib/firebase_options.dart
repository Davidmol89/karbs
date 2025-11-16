import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      throw UnsupportedError('Firebase no está configurado para Web.');
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.windows:
      case TargetPlatform.macOS:
      case TargetPlatform.linux:
        return android; // 🔹 Usa Android como fallback para evitar errores
      default:
        throw UnsupportedError('Plataforma no soportada.');
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyCgxhsvOA-e9VY1FQ1Ta4CVItHHvYeUV6c',
    appId: '1:285352360156:android:6848c41b2da09f1d589c19',
    messagingSenderId: '285352360156',
    projectId: 'appkarbs-f40ee',
    storageBucket: 'appkarbs-f40ee.firebasestorage.app',
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyAkodAeuw_qk1F_ljkONx3UgqeSIoIVJno',
    appId: '1:285352360156:ios:475626b344757f93589c19',
    messagingSenderId: '285352360156',
    projectId: 'appkarbs-f40ee',
    storageBucket: 'appkarbs-f40ee.firebasestorage.app',
    iosBundleId: 'com.example.karbs',
  );
}