import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../core/utils/app_logger.dart';

/// Service untuk menjalankan inferensi deteksi buah & klasifikasi kematangan
/// menggunakan Roboflow Serverless Hosted API.
class RoboflowService {
  static final RoboflowService _instance = RoboflowService._internal();
  factory RoboflowService() => _instance;
  RoboflowService._internal();

  static const String _apiUrl = 'https://serverless.roboflow.com';
  static const String _fruitDetectorModelId = 'fruit-a0qoy/7';
  static const String _mangoModelId = 'mango-classification-iwurb/4';
  static const String _bananaModelId = 'banana-banana-svcdo/1';
  static const String _appleModelId = 'apple-type/1';
  static const String _apiKey = 'CMIlw5O9jWAMNjFAxbjI';

  /// Mengirim gambar ke Roboflow API.
  /// Jika [fruitType] == 'Auto', tahap 1 mendeteksi jenis buah via `fruit-a0qoy/7`,
  /// lalu tahap 2 otomatis memanggil model kematangan Pisang atau Mangga.
  Future<Map<String, dynamic>> predictBananaRipeness(
    String imagePath, {
    String fruitType = 'Auto',
  }) async {
    final imageFile = File(imagePath);
    if (!imageFile.existsSync()) {
      throw Exception('File gambar tidak ditemukan di path: $imagePath');
    }

    final imageBytes = await imageFile.readAsBytes();
    final base64Image = base64Encode(imageBytes);

    String selectedMode = fruitType.toLowerCase();
    String detectedFruitName = fruitType;

    // Tahap 1: Deteksi jenis buah otomatis menggunakan fruit-a0qoy/7
    if (selectedMode == 'auto') {
      final fruitResult = await _inferModel(base64Image, _fruitDetectorModelId);
      final rawFruit = (fruitResult['rawClass'] as String).toLowerCase();
      final fruitConf = fruitResult['confidence'] as double;

      if (rawFruit.isEmpty) {
        return {
          'label': 'Tidak Terdeteksi',
          'fruitName': 'Buah Tidak Dikenal',
          'ripenessStatus': 'Tidak Meyakinkan',
          'confidence': 0.0,
          'isConfident': false,
          'rawClass': '',
        };
      }

      if (rawFruit.contains('banana') || rawFruit.contains('pisang')) {
        selectedMode = 'pisang';
        detectedFruitName = 'Pisang';
      } else if (rawFruit.contains('mango') || rawFruit.contains('mangga')) {
        selectedMode = 'mangga';
        detectedFruitName = 'Mangga';
      } else if (rawFruit.contains('apple') || rawFruit.contains('apel')) {
        selectedMode = 'apel';
        detectedFruitName = 'Apel';
      } else {
        // Buah lain yang belum memiliki model klasifikasi kematangan khusus
        final parsed = _parseFruitDetectorLabel(
          fruitResult['rawClass'] as String,
        );
        final fruitId = parsed['fruitName']!;
        final clamped = fruitConf.clamp(0.01, 1.0).toDouble();
        return {
          'label': '$fruitId (Tidak Terdeteksi)',
          'fruitName': fruitId,
          'ripenessStatus': 'Tidak Terdeteksi',
          'confidence': clamped,
          'isConfident': clamped >= 0.60,
          'rawClass': fruitResult['rawClass'],
        };
      }
    }

    // Tahap 2: Klasifikasi kematangan sesuai jenis buah
    String modelId;
    String displayFruitName;
    if (selectedMode == 'pisang') {
      modelId = _bananaModelId;
      displayFruitName = 'Pisang';
    } else if (selectedMode == 'apel') {
      modelId = _appleModelId;
      displayFruitName = 'Apel';
    } else {
      modelId = _mangoModelId;
      displayFruitName = detectedFruitName == 'Auto'
          ? 'Mangga'
          : detectedFruitName;
    }

    final ripenessResult = await _inferModel(base64Image, modelId);
    final rawClass = ripenessResult['rawClass'] as String;
    final confidence = ripenessResult['confidence'] as double;

    if (rawClass.isEmpty) {
      return {
        'label': 'Tidak Terdeteksi',
        'fruitName': displayFruitName,
        'ripenessStatus': 'Tidak Meyakinkan',
        'confidence': 0.0,
        'isConfident': false,
        'rawClass': '',
      };
    }

    final ripenessStatus = _mapRoboflowClassToIndonesian(rawClass);
    final clampedConfidence = confidence.clamp(0.01, 1.0).toDouble();
    final isConfident = clampedConfidence >= 0.60;

    return {
      'label': '$displayFruitName $ripenessStatus',
      'fruitName': displayFruitName,
      'ripenessStatus': ripenessStatus,
      'confidence': clampedConfidence,
      'isConfident': isConfident,
      'rawClass': rawClass,
    };
  }

  /// untuk memanggil satu model Roboflow Serverless API.
  Future<Map<String, dynamic>> _inferModel(
    String base64Image,
    String modelId,
  ) async {
    final uri = Uri.parse('$_apiUrl/$modelId?api_key=$_apiKey');
    AppLogger.log('Mengirim gambar ke Roboflow API: $modelId');

    final response = await http
        .post(
          uri,
          headers: {'Content-Type': 'application/x-www-form-urlencoded'},
          body: base64Image,
        )
        .timeout(const Duration(seconds: 30));

    if (response.statusCode != 200) {
      AppLogger.error(
        'Roboflow API error ($modelId, HTTP ${response.statusCode}): ${response.body}',
      );
      throw Exception(
        'Gagal menganalisis via Roboflow API (HTTP ${response.statusCode})',
      );
    }

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    AppLogger.log('Roboflow raw response ($modelId): $data');

    String rawClass = '';
    double confidence = 0.0;

    if (data.containsKey('top') && data['top'] != null) {
      rawClass = data['top'].toString();
      confidence = (data['confidence'] as num?)?.toDouble() ?? 0.0;
    } else if (data['predictions'] is List &&
        (data['predictions'] as List).isNotEmpty) {
      final preds = List<Map<String, dynamic>>.from(
        (data['predictions'] as List).map(
          (e) => Map<String, dynamic>.from(e as Map),
        ),
      );
      preds.sort(
        (a, b) => ((b['confidence'] as num?) ?? 0).compareTo(
          (a['confidence'] as num?) ?? 0,
        ),
      );
      rawClass = preds.first['class']?.toString() ?? '';
      confidence = (preds.first['confidence'] as num?)?.toDouble() ?? 0.0;
    } else if (data['predictions'] is Map) {
      final predsMap = Map<String, dynamic>.from(data['predictions'] as Map);
      String bestKey = '';
      double bestScore = -1.0;
      predsMap.forEach((key, value) {
        final score = value is Map
            ? ((value['confidence'] as num?)?.toDouble() ?? 0.0)
            : ((value as num?)?.toDouble() ?? 0.0);
        if (score > bestScore) {
          bestScore = score;
          bestKey = key;
        }
      });
      rawClass = bestKey;
      confidence = bestScore < 0 ? 0.0 : bestScore;
    }

    return {'rawClass': rawClass, 'confidence': confidence};
  }

  Map<String, String> _parseFruitDetectorLabel(String rawClass) {
    var normalized = rawClass.toLowerCase().trim().replaceAll('-', '_');
    var ripenessStatus = 'Terdeteksi';

    if (normalized.contains('rotten')) {
      ripenessStatus = 'Busuk';
      normalized = normalized.replaceAll('rotten', '');
    } else if (normalized.contains('overripe')) {
      ripenessStatus = 'Terlalu Matang';
      normalized = normalized.replaceAll('overripe', '');
    } else if (normalized.contains('unripe')) {
      ripenessStatus = 'Mentah';
      normalized = normalized.replaceAll('unripe', '');
    } else if (normalized.contains('fresh')) {
      ripenessStatus = 'Matang';
      normalized = normalized.replaceAll('fresh', '');
    } else if (normalized.contains('ripe')) {
      ripenessStatus = 'Matang';
      normalized = normalized.replaceAll('ripe', '');
    }

    normalized = normalized.replaceAll('_', ' ').trim();
    final translatedFruit = _translateFruitName(normalized);

    return {'fruitName': translatedFruit, 'ripenessStatus': ripenessStatus};
  }

  String _translateFruitName(String fruitKey) {
    const fruitMap = {
      'watermelon': 'Semangka',
      'mango': 'Mangga',
      'banana': 'Pisang',
      'apple': 'Apel',
      'orange': 'Jeruk',
      'pomelo': 'Jeruk Bali',
      'papaya': 'Pepaya',
      'grape': 'Anggur',
      'grapes': 'Anggur',
      'pineapple': 'Nanas',
      'strawberry': 'Stroberi',
      'guava': 'Jambu',
      'durian': 'Durian',
      'avocado': 'Alpukat',
      'lemon': 'Lemon',
      'lime': 'Jeruk Nipis',
      'pear': 'Pir',
      'kiwi': 'Kiwi',
      'melon': 'Melon',
      'dragonfruit': 'Buah Naga',
      'dragon fruit': 'Buah Naga',
      'rambutan': 'Rambutan',
      'mangosteen': 'Manggis',
      'salak': 'Salak',
      'coconut': 'Kelapa',
      'tomato': 'Tomat',
      'pomegranate': 'Delima',
    };

    if (fruitMap.containsKey(fruitKey)) {
      return fruitMap[fruitKey]!;
    }
    return _capitalize(fruitKey.isEmpty ? 'Buah' : fruitKey);
  }

  String _capitalize(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1);
  }

  /// Memetakan kelas model Roboflow ke label Bahasa Indonesia.
  String _mapRoboflowClassToIndonesian(String rawClass) {
    final normalized = rawClass
        .toLowerCase()
        .trim()
        .replaceAll('_', ' ')
        .replaceAll('-', ' ')
        .replaceAll(RegExp(r'\s+'), ' ');

    if (normalized.contains('rotten') || normalized.contains('busuk')) {
      return 'Busuk';
    }
    if (normalized.contains('overripe') ||
        normalized.contains('over ripe') ||
        normalized.contains('terlalu matang')) {
      return 'Terlalu Matang';
    }
    if (normalized.contains('unripe') || normalized.contains('mentah')) {
      return 'Mentah';
    }
    if (normalized.contains('semiripe') ||
        normalized.contains('semi ripe') ||
        normalized.contains('setengah matang')) {
      return 'Setengah Matang';
    }
    if (normalized.contains('fresh') ||
        normalized.contains('ripe') ||
        normalized.contains('matang')) {
      return 'Matang';
    }
    return rawClass;
  }
}
