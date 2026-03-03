import 'package:flutter/foundation.dart';

class ApiConfig {
  static String get baseUrl {
    const override = String.fromEnvironment('API_BASE_URL');
    if (override.trim().isNotEmpty) return _normalizeBaseUrl(override);

    if (kIsWeb) {
      final host = Uri.base.host;
      final scheme = Uri.base.scheme.isNotEmpty ? Uri.base.scheme : 'http';
      return _normalizeBaseUrl(
        '$scheme://${host.isNotEmpty ? host : 'localhost'}:5000',
      );
    }

    return _normalizeBaseUrl('http://127.0.0.1:5000');
  }

  static String _normalizeBaseUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.endsWith('/')) return trimmed.substring(0, trimmed.length - 1);
    return trimmed;
  }

  static const String apiPrefix = '/api';

  static String get apiUrl => '$baseUrl$apiPrefix';
}
