import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/l10n/app_strings.dart';
import '../data/contracts/models.dart';
import '../data/contracts/repositories.dart';
import '../data/local/app_database.dart';
import '../data/local/bundled_template_source.dart';
import '../data/local/secure_token_store.dart';
import '../data/remote/supabase_config.dart';
import '../data/remote/supabase_repositories.dart';
import '../data/repositories/local_repositories.dart';
import '../data/repositories/web_preview_repositories.dart';
import '../features/editor/photo_store.dart';
import '../features/export/export_service.dart';

/// Phase 2/3 local guest user ID (replaced by Supabase `auth.uid()` once signed in).
const String localGuestUserId = 'local_guest';

final Provider<SecureTokenStore> secureTokenStoreProvider =
    Provider<SecureTokenStore>((ref) => SecureTokenStore());

final Provider<SupabaseClient?> supabaseClientProvider =
    Provider<SupabaseClient?>((ref) {
  if (!SupabaseConfig.isConfigured) {
    return null;
  }
  return Supabase.instance.client;
});

final Provider<AuthRepository?> authRepositoryProvider =
    Provider<AuthRepository?>((ref) {
  final SupabaseClient? client = ref.watch(supabaseClientProvider);
  if (client == null) {
    return null;
  }
  return SupabaseAuthRepository(client);
});

final Provider<BillingRepository> billingRepositoryProvider =
    Provider<BillingRepository>((ref) {
  final SupabaseClient? client = ref.watch(supabaseClientProvider);
  if (client == null) {
    return const LocalFreeBillingRepository();
  }
  return SupabaseBillingRepository(client);
});

final Provider<FeedbackRepository> feedbackRepositoryProvider =
    Provider<FeedbackRepository>((ref) {
  final SupabaseClient? client = ref.watch(supabaseClientProvider);
  if (client == null) {
    return const UnconfiguredFeedbackRepository();
  }
  return SupabaseFeedbackRepository(client);
});

final Provider<WebPreviewStore> webPreviewStoreProvider =
    Provider<WebPreviewStore>((ref) => WebPreviewStore());

final Provider<AppDatabase> appDatabaseProvider = Provider<AppDatabase>((ref) {
  final AppDatabase db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final Provider<ProfileRepository> profileRepositoryProvider =
    Provider<ProfileRepository>((ref) {
  if (kIsWeb) {
    return WebPreviewProfileRepository(ref.watch(webPreviewStoreProvider));
  }
  return LocalProfileRepository(ref.watch(appDatabaseProvider));
});

final Provider<TemplateRepository> templateRepositoryProvider =
    Provider<TemplateRepository>((ref) {
  return LocalTemplateRepository(const BundledTemplateSource());
});

final Provider<DesignRepository> designRepositoryProvider =
    Provider<DesignRepository>((ref) {
  if (kIsWeb) {
    return WebPreviewDesignRepository(ref.watch(webPreviewStoreProvider));
  }
  return LocalDesignRepository(ref.watch(appDatabaseProvider));
});

final Provider<ConsentRepository> consentRepositoryProvider =
    Provider<ConsentRepository>((ref) {
  if (kIsWeb) {
    return WebPreviewConsentRepository(ref.watch(webPreviewStoreProvider));
  }
  return LocalConsentRepository(ref.watch(appDatabaseProvider));
});

class _FullSessionWipeService implements SessionWipeService {
  _FullSessionWipeService({
    required SecureTokenStore tokens,
    required AuthRepository? auth,
    AppDatabase? db,
    WebPreviewStore? webStore,
  })  : _db = db,
        _webStore = webStore,
        _tokens = tokens,
        _auth = auth;

  final AppDatabase? _db;
  final WebPreviewStore? _webStore;
  final SecureTokenStore _tokens;
  final AuthRepository? _auth;

  @override
  Future<void> wipeAllUserData() async {
    await _auth?.signOut();
    await _tokens.clearAll();
    if (_webStore != null) {
      _webStore.wipeAll();
    } else if (_db != null) {
      await _db.wipeAllUserData();
    }
    await wipeAllSavedPhotos();
    await const ExportService().cleanupTempExports();
  }
}

final Provider<SessionWipeService> sessionWipeServiceProvider =
    Provider<SessionWipeService>((ref) {
  if (kIsWeb) {
    return _FullSessionWipeService(
      webStore: ref.watch(webPreviewStoreProvider),
      tokens: ref.watch(secureTokenStoreProvider),
      auth: ref.watch(authRepositoryProvider),
    );
  }
  return _FullSessionWipeService(
    db: ref.watch(appDatabaseProvider),
    tokens: ref.watch(secureTokenStoreProvider),
    auth: ref.watch(authRepositoryProvider),
  );
});

final StateProvider<String> activeUserIdProvider =
    StateProvider<String>((ref) => localGuestUserId);

final StateProvider<AppLanguage> appLanguageProvider =
    StateProvider<AppLanguage>((ref) => AppLanguage.en);

final Provider<AppStrings> appStringsProvider = Provider<AppStrings>((ref) {
  return AppStrings(ref.watch(appLanguageProvider));
});

final FutureProvider<EntitlementInfo> entitlementProvider =
    FutureProvider<EntitlementInfo>((ref) async {
  final String userId = ref.watch(activeUserIdProvider);
  return ref.watch(billingRepositoryProvider).getEntitlement(userId);
});

final FutureProvider<UserProfile?> userProfileProvider =
    FutureProvider<UserProfile?>((ref) async {
  final String userId = ref.watch(activeUserIdProvider);
  final UserProfile? profile =
      await ref.watch(profileRepositoryProvider).getProfile(userId);
  return profile;
});

final FutureProvider<BusinessProfile?> businessProfileProvider =
    FutureProvider<BusinessProfile?>((ref) async {
  final String userId = ref.watch(activeUserIdProvider);
  return ref.watch(profileRepositoryProvider).getBusiness(userId);
});

final FutureProvider<ConsentRecord?> consentRecordProvider =
    FutureProvider<ConsentRecord?>((ref) async {
  final String userId = ref.watch(activeUserIdProvider);
  return ref.watch(consentRepositoryProvider).getLatest(userId);
});

final StateProvider<String> galleryFormatFilterProvider =
    StateProvider<String>((ref) => 'all');

final FutureProvider<List<TemplateCatalogItem>> allTemplatesProvider =
    FutureProvider<List<TemplateCatalogItem>>((ref) async {
  return ref.watch(templateRepositoryProvider).listPublished(format: 'all');
});

final FutureProvider<List<TemplateCatalogItem>> templateGalleryProvider =
    FutureProvider<List<TemplateCatalogItem>>((ref) async {
  final String format = ref.watch(galleryFormatFilterProvider);
  return ref.watch(templateRepositoryProvider).listPublished(format: format);
});

final FutureProvider<List<SavedDesign>> myDesignsProvider =
    FutureProvider<List<SavedDesign>>((ref) async {
  final String userId = ref.watch(activeUserIdProvider);
  return ref.watch(designRepositoryProvider).listByUser(userId);
});
