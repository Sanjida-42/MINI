import 'package:flutter/foundation.dart';

/// Debug-only logger.
///
/// Nothing is emitted in release/profile builds, so identifiers and error
/// payloads never reach logcat on a shipped build. Still redact obvious PII
/// with [redact] so debug logs stay safe to paste into issues.
class AppLog {
  const AppLog._();

  /// Informational message. Dropped entirely outside debug builds.
  static void d(Object? message) {
    if (kDebugMode) debugPrint('$message');
  }

  /// Error message with optional error object and stack trace.
  static void e(Object? message, [Object? error, StackTrace? stack]) {
    if (!kDebugMode) return;
    debugPrint('$message');
    if (error != null) debugPrint('  error: $error');
    if (stack != null) debugPrint('$stack');
  }

  /// Masks a value that may identify a user (email, uid, phone).
  ///
  /// `alice@example.com` -> `al***@example.com`, `abc123xyz789` -> `abc***789`.
  static String redact(String? value) {
    if (value == null || value.isEmpty) return '<none>';

    final atIndex = value.indexOf('@');
    if (atIndex > 0) {
      final name = value.substring(0, atIndex);
      final domain = value.substring(atIndex);
      final head = name.length <= 2 ? name : name.substring(0, 2);
      return '$head***$domain';
    }

    if (value.length <= 6) return '***';
    return '${value.substring(0, 3)}***${value.substring(value.length - 3)}';
  }
}
