import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/risk_result.dart';

/// Talks to the MicroSense backend (see `microsense-backend/` from the API
/// side of the project).
///
/// BASE URL NOTES:
/// - Android emulator: 10.0.2.2 maps to your machine's localhost. Keep the
///   default below when running on the Android emulator.
/// - iOS simulator: use 'http://127.0.0.1:4000' instead (iOS simulator
///   shares the host's localhost directly).
/// - Physical device (Android or iOS): use your machine's LAN IP, e.g.
///   'http://192.168.1.23:4000' — the phone and laptop must be on the same
///   Wi-Fi network, and the backend must be started with host 0.0.0.0.
class ApiService {
  // Change this one line depending on where you're running the app.
  static const String baseUrl = 'http://10.0.2.2:4000';

  static const Duration _timeout = Duration(seconds: 15);

  Future<ScanResponse> scanBarcode(String barcode) async {
    final uri = Uri.parse('$baseUrl/scan/barcode');
    final response = await http
        .post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'barcode': barcode}),
        )
        .timeout(_timeout);

    return _handleScanResponse(response);
  }

  Future<ScanResponse> scanOcrText(String rawIngredientText) async {
    final uri = Uri.parse('$baseUrl/scan/ocr');
    final response = await http
        .post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'text': rawIngredientText}),
        )
        .timeout(_timeout);

    return _handleScanResponse(response);
  }

  Future<bool> submitReport({
    required String barcode,
    required String message,
  }) async {
    final uri = Uri.parse('$baseUrl/report');
    final response = await http
        .post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'barcode': barcode, 'message': message}),
        )
        .timeout(_timeout);

    return response.statusCode == 200 || response.statusCode == 201;
  }

  ScanResponse _handleScanResponse(http.Response response) {
    final Map<String, dynamic> body = jsonDecode(response.body);

    if (response.statusCode == 404) {
      throw ApiException(
        body['message']?.toString() ??
            'Product not found. Try scanning the ingredients label instead.',
        statusCode: 404,
      );
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        body['message']?.toString() ?? 'Something went wrong. Please retry.',
        statusCode: response.statusCode,
      );
    }

    return ScanResponse.fromJson(body);
  }
}

class ApiException implements Exception {
  final String message;
  final int statusCode;
  ApiException(this.message, {required this.statusCode});

  @override
  String toString() => message;
}
