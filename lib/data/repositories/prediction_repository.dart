import 'dart:convert';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:image/image.dart' as img;
import '../models/fruit_prediction_model.dart';
import 'auth_repository.dart';
import '../../core/utils/app_logger.dart';

class PredictionRepository {
  static final PredictionRepository _instance = PredictionRepository._internal();
  factory PredictionRepository() => _instance;
  PredictionRepository._internal();

  static const String _collectionName = 'predictions';
  final AuthRepository _authRepository = AuthRepository();

  FirebaseFirestore get _firestore => FirebaseFirestore.instance;

  Future<void> _ensureInitialized() async {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
  }

  /// Mengambil semua riwayat pemindaian dari Cloud Firestore untuk user yang sedang aktif
  Future<List<FruitPredictionModel>> getHistory() async {
    try {
      await _ensureInitialized();
      final currentUser = await _authRepository.loadCurrentUser();
      if (currentUser == null || currentUser.id.isEmpty) {
        return [];
      }

      final snapshot = await _firestore
          .collection(_collectionName)
          .where('userId', isEqualTo: currentUser.id)
          .get();

      final items = snapshot.docs
          .map((doc) => FruitPredictionModel.fromMap(doc.data()))
          .toList();

      // Urutkan dari yang terbaru (descending) di sisi klien agar tidak memerlukan composite index Firestore
      items.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return items;
    } catch (e, stackTrace) {
      AppLogger.error('Gagal mengambil riwayat scan dari Firestore', e, stackTrace);
      return [];
    }
  }

  /// Mengompres gambar menjadi thumbnail Base64 kecil (< 100 KB) agar aman disimpan di Firestore
  Future<String?> _compressImageToBase64(String imagePath) async {
    try {
      if (imagePath.isEmpty) return null;
      final file = File(imagePath);
      if (!file.existsSync()) return null;

      final bytes = await file.readAsBytes();
      final decoded = img.decodeImage(bytes);
      if (decoded == null) return null;

      final resized = img.copyResize(decoded, width: 300);
      final jpgBytes = img.encodeJpg(resized, quality: 65);
      return base64Encode(jpgBytes);
    } catch (e) {
      AppLogger.error('Gagal mengompres gambar ke Base64', e);
      return null;
    }
  }

  /// Menyimpan hasil pemindaian baru ke Cloud Firestore (dengan foto terkompresi Base64)
  Future<void> savePrediction(FruitPredictionModel prediction) async {
    try {
      await _ensureInitialized();
      final currentUser = await _authRepository.loadCurrentUser();
      final effectiveUserId = currentUser?.id ?? prediction.userId;

      final compressedBase64 = prediction.imageBase64 ??
          await _compressImageToBase64(prediction.imagePath);

      final updatedPrediction = FruitPredictionModel(
        id: prediction.id,
        userId: effectiveUserId,
        fruitName: prediction.fruitName,
        ripenessStatus: prediction.ripenessStatus,
        confidence: prediction.confidence,
        imagePath: prediction.imagePath,
        imageBase64: compressedBase64,
        createdAt: prediction.createdAt,
      );

      await _firestore
          .collection(_collectionName)
          .doc(updatedPrediction.id)
          .set(updatedPrediction.toMap());

      AppLogger.log(
        'Hasil prediksi berhasil disimpan ke Firestore untuk User ($effectiveUserId) dengan ID: ${prediction.id}',
      );
    } catch (e, stackTrace) {
      AppLogger.error('Gagal menyimpan hasil prediksi ke Firestore', e, stackTrace);
      rethrow;
    }
  }

  /// Menghapus satu data pemindaian berdasarkan id di Cloud Firestore
  Future<void> deletePrediction(String id) async {
    try {
      await _firestore.collection(_collectionName).doc(id).delete();
      AppLogger.log('Data prediksi ID $id berhasil dihapus dari Firestore');
    } catch (e, stackTrace) {
      AppLogger.error('Gagal menghapus data prediksi dari Firestore', e, stackTrace);
      rethrow;
    }
  }

  /// Menghapus seluruh riwayat pemindaian milik user yang sedang aktif di Cloud Firestore
  Future<void> clearHistory() async {
    try {
      final currentUser = await _authRepository.loadCurrentUser();
      if (currentUser == null || currentUser.id.isEmpty) return;

      final snapshot = await _firestore
          .collection(_collectionName)
          .where('userId', isEqualTo: currentUser.id)
          .get();

      final batch = _firestore.batch();
      for (final doc in snapshot.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
      AppLogger.log('Riwayat prediksi di Firestore berhasil dibersihkan');
    } catch (e, stackTrace) {
      AppLogger.error('Gagal membersihkan riwayat prediksi di Firestore', e, stackTrace);
      rethrow;
    }
  }
}
