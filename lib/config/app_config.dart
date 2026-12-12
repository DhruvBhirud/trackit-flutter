import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

class AppConfig {
  static const String _envApiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: '',
  );

  static String get defaultApiBaseUrl {
    if (_envApiBaseUrl.trim().isNotEmpty) {
      return normalizeBaseUrl(_envApiBaseUrl);
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8000';
    }
    return 'http://localhost:8000';
  }

  static String normalizeBaseUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return defaultApiBaseUrl;
    return trimmed.replaceAll(RegExp(r'/+$'), '');
  }

  static String? tmdbImageUrl(String? path, {String size = 'w185'}) {
    if (path == null || path.trim().isEmpty) return null;
    if (path.startsWith('http://') || path.startsWith('https://')) return path;
    final normalized = path.startsWith('/') ? path : '/$path';
    return 'https://image.tmdb.org/t/p/$size$normalized';
  }

  static String? formatReleaseDate(String? isoDate) {
    if (isoDate == null || isoDate.trim().isEmpty) return null;
    final clean = isoDate.trim();
    final datePart = clean.length >= 10 ? clean.substring(0, 10) : clean;
    final parsed = DateTime.tryParse('${datePart}T00:00:00Z');
    if (parsed == null) return clean;
    return DateFormat('MMM d, y').format(parsed.toUtc());
  }

  static String formatRelativeTime(String? isoTimestamp) {
    if (isoTimestamp == null || isoTimestamp.trim().isEmpty) return '';
    final parsed = DateTime.tryParse(isoTimestamp);
    if (parsed == null) return isoTimestamp;
    final diff = DateTime.now().toUtc().difference(parsed.toUtc());
    if (diff.inSeconds < 60) return 'just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return DateFormat('MMM d, y').format(parsed.toLocal());
  }
}
