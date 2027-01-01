import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/errors/app_error.dart';
import '../../core/security/log_redactor.dart';
import '../contracts/models.dart';
import '../contracts/repositories.dart';

/// Remote Supabase adapter implementing `AuthRepository`.
/// Kept strictly under `lib/data/remote/` — features never import `supabase_flutter`.
class SupabaseAuthRepository implements AuthRepository {
  SupabaseAuthRepository(this._client);

  final SupabaseClient _client;
  static final RegExp _indiaPhoneRegex = RegExp(r'^\+91[6-9]\d{9}$');
  static final RegExp _otpRegex = RegExp(r'^\d{6}$');

  @override
  Future<void> sendOtp(String e164Phone) async {
    final String normalized = e164Phone.trim();
    if (!_indiaPhoneRegex.hasMatch(normalized)) {
      throw const ValidationAppError('invalid_phone_country');
    }
    try {
      await _client.auth.signInWithOtp(phone: normalized);
    } catch (e) {
      AppLogger.warn('Auth', 'OTP send failed: ${e.toString()}');
      // Uniform error avoids phone-number enumeration (`S-10`).
      throw const ValidationAppError('otp_request_failed');
    }
  }

  @override
  Future<String> verifyOtp({
    required String e164Phone,
    required String otp,
  }) async {
    final String normalized = e164Phone.trim();
    final String code = otp.trim();
    if (!_indiaPhoneRegex.hasMatch(normalized) || !_otpRegex.hasMatch(code)) {
      throw const ValidationAppError('invalid_otp_input');
    }
    try {
      final AuthResponse res = await _client.auth.verifyOTP(
        phone: normalized,
        token: code,
        type: OtpType.sms,
      );
      final User? user = res.user;
      if (user == null) {
        throw const ValidationAppError('otp_verify_failed');
      }
      return user.id;
    } catch (e) {
      AppLogger.warn('Auth', 'OTP verify failed: ${e.toString()}');
      throw const ValidationAppError('otp_verify_failed');
    }
  }

  @override
  Future<void> signOut() async {
    await _client.auth.signOut();
  }

  @override
  Future<void> requestAccountDeletion() async {
    final FunctionResponse res = await _client.functions.invoke(
      'delete-account',
      method: HttpMethod.post,
    );
    if (res.status < 200 || res.status >= 300) {
      throw const StorageAppError('account_delete_failed');
    }
  }
}

/// Remote billing adapter — entitlement is strictly server-verified via
/// `verify-purchase` Edge Function (`S-01`).
class SupabaseBillingRepository implements BillingRepository {
  SupabaseBillingRepository(this._client);

  final SupabaseClient _client;

  /// Deterministic `obfuscatedAccountId` passed to Google Play Billing.
  static String obfuscatedAccountIdFor(String userId) {
    return sha256.convert(utf8.encode('postermint:$userId')).toString();
  }

  static final RegExp _uuidRegex = RegExp(
    r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
  );

  @override
  Future<EntitlementInfo> getEntitlement(String userId) async {
    // Guest users have a non-UUID local ID (`local_guest`) and are always Free.
    if (!_uuidRegex.hasMatch(userId) || _client.auth.currentUser == null) {
      return const EntitlementInfo.free();
    }
    try {
      final Map<String, dynamic>? row = await _client
          .from('entitlements')
          .select('plan, status, expires_at')
          .eq('user_id', userId)
          .maybeSingle();
      if (row == null) {
        return const EntitlementInfo.free();
      }
      final String planStr = row['plan'] as String? ?? 'free';
      final String status = row['status'] as String? ?? 'inactive';
      final String? expiresStr = row['expires_at'] as String?;
      return EntitlementInfo(
        plan: planStr == 'pro' ? PlanTier.pro : PlanTier.free,
        status: status,
        expiresAt:
            expiresStr == null ? null : DateTime.tryParse(expiresStr)?.toUtc(),
      );
    } catch (e) {
      AppLogger.warn('Billing', 'Entitlement load failed: ${e.toString()}');
      return const EntitlementInfo.free();
    }
  }

  @override
  Future<EntitlementInfo> verifyPlayPurchase({
    required String productId,
    required String purchaseToken,
  }) async {
    final FunctionResponse res = await _client.functions.invoke(
      'verify-purchase',
      body: <String, Object?>{
        'productId': productId,
        'purchaseToken': purchaseToken,
      },
    );
    if (res.status < 200 || res.status >= 300) {
      throw const ValidationAppError('purchase_verify_failed');
    }
    final Object? data = res.data;
    if (data is Map<Object?, Object?>) {
      final String planStr = data['plan'] as String? ?? 'free';
      final String status = data['status'] as String? ?? 'inactive';
      final String? expiresStr = data['expiresAt'] as String?;
      return EntitlementInfo(
        plan: planStr == 'pro' ? PlanTier.pro : PlanTier.free,
        status: status,
        expiresAt:
            expiresStr == null ? null : DateTime.tryParse(expiresStr)?.toUtc(),
      );
    }
    return const EntitlementInfo.free();
  }
}

/// Offline-safe default billing repository returning Free until Supabase is configured.
class LocalFreeBillingRepository implements BillingRepository {
  const LocalFreeBillingRepository();

  @override
  Future<EntitlementInfo> getEntitlement(String userId) async =>
      const EntitlementInfo.free();

  @override
  Future<EntitlementInfo> verifyPlayPurchase({
    required String productId,
    required String purchaseToken,
  }) async {
    throw const StorageAppError('billing_requires_online_backend');
  }
}

/// Remote write-only adapter forwarding feedback / Pro interest strictly to the
/// `submit-feedback` Edge Function (owner-only database table + optional alert).
class SupabaseFeedbackRepository implements FeedbackRepository {
  SupabaseFeedbackRepository(this._client);

  final SupabaseClient _client;

  @override
  Future<FeedbackDeliveryStatus> submit(FeedbackSubmission submission) async {
    try {
      final String? contact = submission.contact?.trim();
      final FunctionResponse res = await _client.functions.invoke(
        'submit-feedback',
        method: HttpMethod.post,
        body: <String, Object?>{
          'kind': submission.kind.wireValue,
          'category': submission.category.wireValue,
          'message': submission.message.trim(),
          if (contact != null && contact.isNotEmpty) 'contact': contact,
          'appLanguage': submission.language.code,
        },
      );
      if (res.status >= 200 && res.status < 300) {
        return FeedbackDeliveryStatus.sent;
      }
      return FeedbackDeliveryStatus.failed;
    } catch (e) {
      AppLogger.warn('Feedback', 'Submit failed: ${e.toString()}');
      return FeedbackDeliveryStatus.failed;
    }
  }
}

/// Honest offline fallback when Supabase backend keys are not configured.
class UnconfiguredFeedbackRepository implements FeedbackRepository {
  const UnconfiguredFeedbackRepository();

  @override
  Future<FeedbackDeliveryStatus> submit(FeedbackSubmission submission) async {
    return FeedbackDeliveryStatus.backendUnavailable;
  }
}
