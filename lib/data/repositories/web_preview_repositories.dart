import 'dart:convert';

import 'package:postermint_renderer/postermint_renderer.dart';

import '../../core/errors/app_error.dart';
import '../contracts/models.dart';
import '../contracts/repositories.dart';

/// In-memory session store used strictly on Flutter web preview builds so
/// Chrome can run without bundled `sqlite3.wasm` / `drift_worker.js`.
/// Android/native builds always use Drift SQLite (`AppDatabase`).
class WebPreviewStore {
  final Map<String, UserProfile> profiles = <String, UserProfile>{};
  final Map<String, BusinessProfile> businesses = <String, BusinessProfile>{};
  final Map<String, List<ConsentRecord>> consents =
      <String, List<ConsentRecord>>{};
  final Map<String, SavedDesign> designs = <String, SavedDesign>{};

  void wipeAll() {
    profiles.clear();
    businesses.clear();
    consents.clear();
    designs.clear();
  }
}

class WebPreviewProfileRepository implements ProfileRepository {
  WebPreviewProfileRepository(this._store);

  final WebPreviewStore _store;

  @override
  Future<UserProfile?> getProfile(String userId) async =>
      _store.profiles[userId];

  @override
  Future<UserProfile> saveProfile(UserProfile profile) async {
    final UserProfile sanitized = UserProfile(
      userId: profile.userId,
      displayName: TemplateValidator.sanitizeText(profile.displayName),
      phone: TemplateValidator.sanitizeText(profile.phone),
      language: profile.language,
      updatedAt: DateTime.now().toUtc(),
    );
    _store.profiles[sanitized.userId] = sanitized;
    return sanitized;
  }

  @override
  Future<BusinessProfile?> getBusiness(String userId) async {
    BusinessProfile? latest;
    for (final BusinessProfile biz in _store.businesses.values) {
      if (biz.userId != userId) {
        continue;
      }
      if (latest == null || biz.updatedAt.isAfter(latest.updatedAt)) {
        latest = biz;
      }
    }
    return latest;
  }

  @override
  Future<BusinessProfile> saveBusiness(BusinessProfile business) async {
    final BusinessProfile sanitized = BusinessProfile(
      id: business.id,
      userId: business.userId,
      name: TemplateValidator.sanitizeText(business.name),
      tagline: TemplateValidator.sanitizeText(business.tagline),
      phone: TemplateValidator.sanitizeText(business.phone),
      address: TemplateValidator.sanitizeText(business.address),
      updatedAt: DateTime.now().toUtc(),
    );
    _store.businesses[sanitized.id] = sanitized;
    return sanitized;
  }
}

class WebPreviewDesignRepository implements DesignRepository {
  WebPreviewDesignRepository(this._store);

  final WebPreviewStore _store;
  static const int maxBindingsBytes = 65536;
  static const String _editorStateKey = '__editor_state_v1';
  static const int _maxEditorStateBytes = 49152;

  @override
  Future<List<SavedDesign>> listByUser(String userId) async {
    final List<SavedDesign> rows = _store.designs.values
        .where((SavedDesign d) => d.userId == userId)
        .toList(growable: false);
    rows.sort((SavedDesign a, SavedDesign b) => b.updatedAt.compareTo(a.updatedAt));
    return rows;
  }

  @override
  Future<SavedDesign> saveDesign(SavedDesign design) async {
    final Map<String, String> sanitized = <String, String>{};
    for (final MapEntry<String, String> entry in design.bindings.entries) {
      if (entry.key == _editorStateKey) {
        if (utf8.encode(entry.value).length <= _maxEditorStateBytes) {
          sanitized[entry.key] = entry.value;
        }
        continue;
      }
      if (!TemplateValidator.allowedTextBindings.contains(entry.key)) {
        continue;
      }
      sanitized[entry.key] = TemplateValidator.sanitizeText(entry.value);
    }
    if (utf8.encode(jsonEncode(sanitized)).length > maxBindingsBytes) {
      throw const ValidationAppError('design_payload_too_large');
    }

    final String safeTitle = TemplateValidator.sanitizeText(design.title);
    final int nextRevision = design.revision < 1 ? 1 : design.revision + 1;
    final SavedDesign saved = SavedDesign(
      id: design.id,
      userId: design.userId,
      title: safeTitle.isEmpty ? 'Untitled' : safeTitle,
      templateId: design.templateId,
      templateVersion: design.templateVersion,
      revision: nextRevision,
      bindings: Map<String, String>.unmodifiable(sanitized),
      updatedAt: DateTime.now().toUtc(),
    );
    _store.designs[saved.id] = saved;
    return saved;
  }

  @override
  Future<void> deleteDesign({
    required String userId,
    required String designId,
  }) async {
    final SavedDesign? existing = _store.designs[designId];
    if (existing != null && existing.userId == userId) {
      _store.designs.remove(designId);
    }
  }
}

class WebPreviewConsentRepository implements ConsentRepository {
  WebPreviewConsentRepository(this._store);

  final WebPreviewStore _store;

  @override
  Future<ConsentRecord?> getLatest(String userId) async {
    final List<ConsentRecord>? records = _store.consents[userId];
    if (records == null || records.isEmpty) {
      return null;
    }
    return records.last;
  }

  @override
  Future<ConsentRecord> grantConsent(String userId) async {
    final DateTime now = DateTime.now().toUtc();
    final ConsentRecord record = ConsentRecord(
      id: 'c_${now.microsecondsSinceEpoch}',
      userId: userId,
      policyVersion: ConsentRepository.currentPolicyVersion,
      purpose: ConsentRepository.corePurpose,
      grantedAt: now,
    );
    _store.consents.putIfAbsent(userId, () => <ConsentRecord>[]).add(record);
    return record;
  }

  @override
  Future<ConsentRecord> withdrawConsent(String userId) async {
    final List<ConsentRecord>? records = _store.consents[userId];
    if (records == null || records.isEmpty) {
      throw const NotFoundAppError('consent_not_found');
    }
    final ConsentRecord latest = records.last;
    final ConsentRecord withdrawn = ConsentRecord(
      id: latest.id,
      userId: latest.userId,
      policyVersion: latest.policyVersion,
      purpose: latest.purpose,
      grantedAt: latest.grantedAt,
      withdrawnAt: DateTime.now().toUtc(),
    );
    records[records.length - 1] = withdrawn;
    return withdrawn;
  }
}
