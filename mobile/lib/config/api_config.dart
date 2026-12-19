import 'package:flutter/foundation.dart';

/// Resolves the backend REST API base URL with --dart-define override and platform defaults.
class ApiConfig {
  static const String _envBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  static String get defaultBaseUrl {
    if (_envBaseUrl.isNotEmpty) {
      return _normalize(_envBaseUrl);
    }
    if (kIsWeb) {
      return 'http://localhost:5000/api';
    }
    if (defaultTargetPlatform == TargetPlatform.android) {
      // Standard Android emulator loopback alias to host machine's localhost:5000
      return 'http://10.0.2.2:5000/api';
    }
    return 'http://localhost:5000/api';
  }

  static String normalizeBaseUrl(String raw) => _normalize(raw);

  static String _normalize(String raw) {
    final trimmed = raw.trim().replaceAll(RegExp(r'/+$'), '');
    if (trimmed.isEmpty) return 'http://localhost:5000/api';
    return trimmed.endsWith('/api') ? trimmed : '$trimmed/api';
  }
}
