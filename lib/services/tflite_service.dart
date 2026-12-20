import 'roboflow_service.dart';

/// Service inferensi utama yang murni menggunakan Roboflow Serverless API.
class TFLiteService {
  static final TFLiteService _instance = TFLiteService._internal();
  factory TFLiteService() => _instance;
  TFLiteService._internal();

  bool _isLoaded = true;
  bool get isLoaded => _isLoaded;

  Future<void> loadModel() async {
    _isLoaded = true;
  }

  /// Menjalankan klasifikasi murni menggunakan Roboflow API.
  Future<Map<String, dynamic>> predictImage(
    String imagePath, {
    String fruitType = 'Auto',
  }) async {
    return RoboflowService().predictBananaRipeness(
      imagePath,
      fruitType: fruitType,
    );
  }

  void dispose() {
    _isLoaded = false;
  }
}
