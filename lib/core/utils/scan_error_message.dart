import 'package:internet_connection_checker_plus/internet_connection_checker_plus.dart';

const noInternetScanError =
    'Tidak ada koneksi internet. Periksa koneksi Anda lalu coba pindai kembali.';

Future<String> getScanErrorMessage(
  String fallback, {
  Future<bool> Function()? hasInternetAccess,
}) async {
  final isConnected =
      await (hasInternetAccess ??
          () => InternetConnection().hasInternetAccess)();
  return isConnected ? fallback : noInternetScanError;
}
