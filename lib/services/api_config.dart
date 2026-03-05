import 'package:flutter/foundation.dart';

class ApiConfig {
  static const String defaultProductionBaseUrl =
      'https://vivian-cosmetic-backend.onrender.com';

  static String get baseUrl {
    const override = String.fromEnvironment('API_BASE_URL');
    if (override.trim().isNotEmpty) return _normalizeBaseUrl(override);

    if (kIsWeb) {
      final base = Uri.base;
      final host = base.host;
      final scheme = base.scheme.isNotEmpty ? base.scheme : 'http';

      // If the host is empty for any reason, do NOT assume localhost.
      // Using localhost/:5000 in production causes browser timeouts.
      if (host.isEmpty) {
        return _normalizeBaseUrl(defaultProductionBaseUrl);
      }

      final isLocalHost =
          host == 'localhost' || host == '127.0.0.1' || host == '::1';
      final isPrivateIp = RegExp(
        r'^(10\.|192\.168\.|172\.(1[6-9]|2\d|3[0-1])\.)',
      ).hasMatch(host);

      // Hosted sites (e.g., Render static site) must call the backend service host,
      // not the same host on :5000.
      final isHostedDomain = host.endsWith('.onrender.com');

      // For local/LAN dev, backend is usually on :5000.
      // For public hosting (Render static site), the API lives on a different host
      // (the backend service), so default to [defaultProductionBaseUrl].
      if (!isHostedDomain && (isLocalHost || isPrivateIp)) {
        return _normalizeBaseUrl('$scheme://$host:5000');
      }

      return _normalizeBaseUrl(defaultProductionBaseUrl);
    }

    // Mobile/desktop builds:
    // Default to production so installed apps work anywhere.
    // For local dev, override using:
    // `--dart-define=API_BASE_URL=http://<your-lan-ip>:5000`
    return _normalizeBaseUrl(defaultProductionBaseUrl);
  }

  static String _normalizeBaseUrl(String raw) {
    var trimmed = raw.trim();
    if (trimmed.endsWith('/')) {
      trimmed = trimmed.substring(0, trimmed.length - 1);
    }

    // If someone passes a full API URL (ends with /api), strip it.
    if (trimmed.toLowerCase().endsWith('/api')) {
      trimmed = trimmed.substring(0, trimmed.length - 4);
    }

    return trimmed;
  }

  static const String apiPrefix = '/api';

  static String get apiUrl => '$baseUrl$apiPrefix';
}
