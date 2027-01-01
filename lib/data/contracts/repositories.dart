import 'models.dart';

/// Repository contracts consumed by `lib/features/*`.
/// Implementations live strictly in `lib/data/repositories/` (never imported by UI).
abstract interface class ProfileRepository {
  Future<UserProfile?> getProfile(String userId);
  Future<UserProfile> saveProfile(UserProfile profile);

  Future<BusinessProfile?> getBusiness(String userId);
  Future<BusinessProfile> saveBusiness(BusinessProfile business);
}

abstract interface class TemplateRepository {
  Future<List<TemplateCatalogItem>> listPublished({String? format});
  Future<TemplateCatalogItem?> getById(String templateId);
}

abstract interface class DesignRepository {
  Future<List<SavedDesign>> listByUser(String userId);
  Future<SavedDesign> saveDesign(SavedDesign design);
  Future<void> deleteDesign({required String userId, required String designId});
}

abstract interface class ConsentRepository {
  static const String currentPolicyVersion = '1.0';
  static const String corePurpose = 'profile_and_design_storage';

  Future<ConsentRecord?> getLatest(String userId);
  Future<ConsentRecord> grantConsent(String userId);
  Future<ConsentRecord> withdrawConsent(String userId);
}

/// Wipes all user-scoped Drift rows, caches, and temp exports on logout/account switch (`S-11`).
abstract interface class SessionWipeService {
  Future<void> wipeAllUserData();
}

/// Phone OTP authentication contract (`+91` allowlist enforced client + server).
abstract interface class AuthRepository {
  Future<void> sendOtp(String e164Phone);
  Future<String> verifyOtp({required String e164Phone, required String otp});
  Future<void> signOut();
  Future<void> requestAccountDeletion();
}

/// Server-authoritative billing/entitlement contract (Play Billing token verified server-side).
abstract interface class BillingRepository {
  Future<EntitlementInfo> getEntitlement(String userId);
  Future<EntitlementInfo> verifyPlayPurchase({
    required String productId,
    required String purchaseToken,
  });
}

/// Write-only owner inbox contract for user feedback and Pro interest requests.
/// Implementations never expose or list submissions to other users.
abstract interface class FeedbackRepository {
  Future<FeedbackDeliveryStatus> submit(FeedbackSubmission submission);
}

