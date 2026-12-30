import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode, this.code});

  final String message;

  /// Null when the server could not be reached.
  final int? statusCode;
  final String? code;

  @override
  String toString() => message;
}

/// Sends requests to the Django backend.
class ApiClient {
  /// Change it with: flutter run --dart-define=API_BASE_URL=http://...
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://127.0.0.1:8000',
  );

  /// Replaced in tests.
  static http.Client client = http.Client();

  static Future<Map<String, dynamic>> post(
    String path,
    Map<String, dynamic> body, {
    String? accessToken,
    Duration timeout = const Duration(seconds: 20),
  }) async {
    final http.Response response;
    try {
      response = await client
          .post(
            Uri.parse('$baseUrl/api/accounts/$path/'),
            headers: {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
              if (accessToken != null) 'Authorization': 'Bearer $accessToken',
            },
            body: jsonEncode(body),
          )
          .timeout(timeout);
    } on Exception {
      throw const ApiException(
        'Cannot reach the server. Check your connection and try again.',
      );
    }

    Map<String, dynamic>? data;
    try {
      data = jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      data = null; // for example an HTML error page
    }

    if (response.statusCode >= 200 && response.statusCode < 300 && data != null) {
      return data;
    }
    throw ApiException(
      _errorMessage(data),
      statusCode: response.statusCode,
      code: data?['code']?.toString(),
    );
  }

  /// Django sends {"detail": "..."} or {"field": ["...", "..."]}.
  static String _errorMessage(Map<String, dynamic>? data) {
    if (data != null && data.isNotEmpty) {
      final error = data['detail'] ?? data.values.first;
      if (error is String) return error;
      if (error is List && error.isNotEmpty) return error.first.toString();
    }
    return 'Something went wrong on the server. Please try again.';
  }
}
