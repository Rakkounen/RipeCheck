import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'app.dart';
import 'core/utils/app_logger.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await Firebase.initializeApp();
    AppLogger.log('Firebase berhasil diinisialisasi.');
  } catch (e) {
    AppLogger.error('Gagal menginisialisasi Firebase', e);
  }
  runApp(const RipeCheckApp());
}
