import 'package:flutter/foundation.dart';

/// Redacts PII, tokens, OTPs, and secret keys before any log, analytics,
/// or crash breadcrumb is emitted (`S-14`).
class LogRedactor {
  const LogRedactor._();

  static final RegExp _jwtRegex = RegExp(
    r'eyJ[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}\.[A-Za-z0-9_-]{8,}',
  );
  static final RegExp _phoneRegex = RegExp(r'(?:\+91[\s-]?)?[6-9]\d{9}\b');
  static final RegExp _emailRegex = RegExp(
    r'[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}',
  );
  static final RegExp _otpRegex = RegExp(
    r'(otp|code|pin)\s*[:=]\s*["' "'" r']?\d{4,8}["' "'" r']?',
    caseSensitive: false,
  );
  static final RegExp _tokenFieldRegex = RegExp(
    r'(purchase[_-]?token|access[_-]?token|refresh[_-]?token|service[_-]?role|authorization)\s*[:=]\s*["' "'" r']?[^,\s}"' "'" r']+["' "'" r']?',
    caseSensitive: false,
  );

  static String redact(String raw) {
    return raw
        .replaceAll(_jwtRegex, '[REDACTED_JWT]')
        .replaceAllMapped(
          _tokenFieldRegex,
          (Match m) => '${m.group(1)}=[REDACTED_SECRET]',
        )
        .replaceAllMapped(
          _otpRegex,
          (Match m) => '${m.group(1)}=[REDACTED_OTP]',
        )
        .replaceAll(_phoneRegex, '[REDACTED_PHONE]')
        .replaceAll(_emailRegex, '[REDACTED_EMAIL]');
  }
}

/// Safe structured logging wrapper (suppresses debug logs in release builds).
class AppLogger {
  const AppLogger._();

  static void info(String tag, String message) {
    if (kDebugMode) {
      debugPrint('[$tag] ${LogRedactor.redact(message)}');
    }
  }

  static void warn(String tag, String message) {
    if (kDebugMode) {
      debugPrint('[$tag][WARN] ${LogRedactor.redact(message)}');
    }
  }

  static void error(String tag, String message) {
    if (kDebugMode) {
      debugPrint('[$tag][ERR] ${LogRedactor.redact(message)}');
    }
  }
}
