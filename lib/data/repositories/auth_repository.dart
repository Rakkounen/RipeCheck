import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/user_model.dart';
import '../../core/utils/app_logger.dart';

class AuthRepository {
  static final AuthRepository _instance = AuthRepository._internal();
  factory AuthRepository() => _instance;
  AuthRepository._internal();

  static const String _prefCurrentUserKey = 'current_user_data';

  UserModel? _currentUser;
  UserModel? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;

  FirebaseAuth get _auth => FirebaseAuth.instance;
  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  /// Memuat session user yang tersimpan di FirebaseAuth / SharedPreferences
  Future<UserModel?> loadCurrentUser() async {
    if (_currentUser != null) return _currentUser;
    try {
      final fbUser = _auth.currentUser;
      if (fbUser != null) {
        _currentUser = UserModel(
          id: fbUser.uid,
          name: fbUser.displayName ?? fbUser.email?.split('@').first ?? 'Pengguna',
          email: fbUser.email ?? '',
          password: '',
          createdAt: fbUser.metadata.creationTime ?? DateTime.now(),
        );
        await _saveUserSession(_currentUser!);
        return _currentUser;
      }

      final prefs = await SharedPreferences.getInstance();
      final userDataStr = prefs.getString(_prefCurrentUserKey);
      if (userDataStr != null) {
        final map = jsonDecode(userDataStr) as Map<String, dynamic>;
        _currentUser = UserModel.fromMap(map);
      }
    } catch (e) {
      AppLogger.error('Gagal memuat sesi user', e);
    }
    return _currentUser;
  }

  Future<void> _ensureInitialized() async {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
  }

  /// Pendaftaran akun baru ke Firebase Authentication & Firestore
  Future<UserModel> register({
    required String name,
    required String email,
    required String password,
  }) async {
    await _ensureInitialized();
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );

      final fbUser = credential.user!;
      await fbUser.updateDisplayName(name.trim());

      final newUser = UserModel(
        id: fbUser.uid,
        name: name.trim(),
        email: email.trim().toLowerCase(),
        password: '',
        createdAt: DateTime.now(),
      );

      // Simpan profil ringkas ke Firestore collection 'users'
      await _firestore.collection('users').doc(fbUser.uid).set({
        'id': newUser.id,
        'name': newUser.name,
        'email': newUser.email,
        'createdAt': newUser.createdAt.toIso8601String(),
      });

      await _saveUserSession(newUser);
      AppLogger.log('Akun baru berhasil didaftarkan ke Firebase: ${newUser.email}');
      return newUser;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'email-already-in-use') {
        throw Exception('Email sudah terdaftar. Silakan masuk atau gunakan email lain.');
      } else if (e.code == 'weak-password') {
        throw Exception('Kata sandi terlalu lemah (minimal 6 karakter).');
      } else if (e.code == 'invalid-email') {
        throw Exception('Format email tidak valid.');
      }
      throw Exception(e.message ?? 'Gagal mendaftar akun.');
    }
  }

  /// Masuk dengan email dan kata sandi menggunakan Firebase Authentication
  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    await _ensureInitialized();
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );

      final fbUser = credential.user!;
      String displayName = fbUser.displayName ?? '';

      if (displayName.isEmpty) {
        try {
          final doc = await _firestore.collection('users').doc(fbUser.uid).get();
          displayName = (doc.data()?['name'] as String?) ?? '';
        } catch (_) {}
      }

      if (displayName.isEmpty) {
        displayName = fbUser.email?.split('@').first ?? 'Pengguna';
      }

      final user = UserModel(
        id: fbUser.uid,
        name: displayName,
        email: fbUser.email ?? email.trim().toLowerCase(),
        password: '',
        createdAt: fbUser.metadata.creationTime ?? DateTime.now(),
      );

      await _saveUserSession(user);
      AppLogger.log('User berhasil masuk via Firebase: ${user.email}');
      return user;
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found' ||
          e.code == 'wrong-password' ||
          e.code == 'invalid-credential') {
        throw Exception('Email atau kata sandi tidak sesuai.');
      } else if (e.code == 'invalid-email') {
        throw Exception('Format email tidak valid.');
      }
      throw Exception(e.message ?? 'Gagal masuk ke akun.');
    }
  }

  /// Keluar dari akun (logout)
  Future<void> logout() async {
    _currentUser = null;
    try {
      await _auth.signOut();
    } catch (_) {}
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_prefCurrentUserKey);
    AppLogger.log('User berhasil logout');
  }

  Future<void> _saveUserSession(UserModel user) async {
    _currentUser = user;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefCurrentUserKey, jsonEncode(user.toMap()));
  }
}
