import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:postermint_renderer/postermint_renderer.dart';

import '../../core/errors/app_error.dart';
import '../../core/l10n/app_strings.dart';
import '../contracts/models.dart';
import '../contracts/repositories.dart';
import '../local/app_database.dart';
import '../local/bundled_template_source.dart';

class LocalProfileRepository implements ProfileRepository {
  LocalProfileRepository(this._db);

  final AppDatabase _db;

  @override
  Future<UserProfile?> getProfile(String userId) async {
    final ProfileRow? row = await (_db.select(_db.profileRows)
          ..where((ProfileRows tbl) => tbl.userId.equals(userId)))
        .getSingleOrNull();
    if (row == null) {
      return null;
    }
    return UserProfile(
      userId: row.userId,
      displayName: row.displayName,
      phone: row.phone,
      language: AppLanguage.fromCode(row.language),
      updatedAt: row.updatedAt,
    );
  }

  @override
  Future<UserProfile> saveProfile(UserProfile profile) async {
    final DateTime now = DateTime.now().toUtc();
    final String safeName = TemplateValidator.sanitizeText(profile.displayName);
    final String safePhone = TemplateValidator.sanitizeText(profile.phone);
    await _db.into(_db.profileRows).insertOnConflictUpdate(
          ProfileRowsCompanion.insert(
            userId: profile.userId,
            displayName: safeName,
            phone: safePhone,
            language: Value<String>(profile.language.code),
            updatedAt: now,
          ),
        );
    return UserProfile(
      userId: profile.userId,
      displayName: safeName,
      phone: safePhone,
      language: profile.language,
      updatedAt: now,
    );
  }

  @override
  Future<BusinessProfile?> getBusiness(String userId) async {
    final BusinessRow? row = await (_db.select(_db.businessRows)
          ..where((BusinessRows tbl) => tbl.userId.equals(userId))
          ..orderBy(<OrderingTerm Function(BusinessRows)>[
            (BusinessRows tbl) => OrderingTerm.desc(tbl.updatedAt),
          ])
          ..limit(1))
        .getSingleOrNull();
    if (row == null) {
      return null;
    }
    return BusinessProfile(
      id: row.id,
      userId: row.userId,
      name: row.name,
      tagline: row.tagline,
      phone: row.phone,
      address: row.address,
      updatedAt: row.updatedAt,
    );
  }

  @override
  Future<BusinessProfile> saveBusiness(BusinessProfile business) async {
    final DateTime now = DateTime.now().toUtc();
    final String safeName = TemplateValidator.sanitizeText(business.name);
    final String safeTagline = TemplateValidator.sanitizeText(business.tagline);
    final String safePhone = TemplateValidator.sanitizeText(business.phone);
    final String safeAddress = TemplateValidator.sanitizeText(business.address);
    await _db.into(_db.businessRows).insertOnConflictUpdate(
          BusinessRowsCompanion.insert(
            id: business.id,
            userId: business.userId,
            name: safeName,
            tagline: Value<String>(safeTagline),
            phone: Value<String>(safePhone),
            address: Value<String>(safeAddress),
            updatedAt: now,
          ),
        );
    return BusinessProfile(
      id: business.id,
      userId: business.userId,
      name: safeName,
      tagline: safeTagline,
      phone: safePhone,
      address: safeAddress,
      updatedAt: now,
    );
  }
}

class LocalTemplateRepository implements TemplateRepository {
  LocalTemplateRepository(this._source);

  final BundledTemplateSource _source;
  List<TemplateCatalogItem>? _cache;

  Future<List<TemplateCatalogItem>> _ensureLoaded() async {
    _cache ??= await _source.loadAll();
    return _cache!;
  }

  @override
  Future<List<TemplateCatalogItem>> listPublished({String? format}) async {
    final List<TemplateCatalogItem> all = await _ensureLoaded();
    if (format == null || format.isEmpty || format == 'all') {
      return all;
    }
    return all
        .where((TemplateCatalogItem item) => item.format == format)
        .toList(growable: false);
  }

  @override
  Future<TemplateCatalogItem?> getById(String templateId) async {
    final List<TemplateCatalogItem> all = await _ensureLoaded();
    for (final TemplateCatalogItem item in all) {
      if (item.id == templateId) {
        return item;
      }
    }
    return null;
  }
}

class LocalDesignRepository implements DesignRepository {
  LocalDesignRepository(this._db);

  final AppDatabase _db;
  static const int maxBindingsBytes = 65536; // Conservative local cap (< server 256 KB)
  static const String _editorStateKey = '__editor_state_v1';
  static const int _maxEditorStateBytes = 49152;

  @override
  Future<List<SavedDesign>> listByUser(String userId) async {
    final List<DesignRow> rows = await (_db.select(_db.designRows)
          ..where((DesignRows tbl) => tbl.userId.equals(userId))
          ..orderBy(<OrderingTerm Function(DesignRows)>[
            (DesignRows tbl) => OrderingTerm.desc(tbl.updatedAt),
          ]))
        .get();
    return rows.map(_mapRow).toList(growable: false);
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
    final String encoded = jsonEncode(sanitized);
    if (utf8.encode(encoded).length > maxBindingsBytes) {
      throw const ValidationAppError('design_payload_too_large');
    }

    final DateTime now = DateTime.now().toUtc();
    final String safeTitle = TemplateValidator.sanitizeText(design.title);
    final int nextRevision = design.revision < 1 ? 1 : design.revision + 1;

    await _db.into(_db.designRows).insertOnConflictUpdate(
          DesignRowsCompanion.insert(
            id: design.id,
            userId: design.userId,
            title: safeTitle.isEmpty ? 'Untitled' : safeTitle,
            templateId: design.templateId,
            templateVersion: design.templateVersion,
            revision: Value<int>(nextRevision),
            bindingsJson: encoded,
            updatedAt: now,
          ),
        );

    return SavedDesign(
      id: design.id,
      userId: design.userId,
      title: safeTitle.isEmpty ? 'Untitled' : safeTitle,
      templateId: design.templateId,
      templateVersion: design.templateVersion,
      revision: nextRevision,
      bindings: Map<String, String>.unmodifiable(sanitized),
      updatedAt: now,
    );
  }

  @override
  Future<void> deleteDesign({
    required String userId,
    required String designId,
  }) async {
    await (_db.delete(_db.designRows)
          ..where(
            (DesignRows tbl) =>
                tbl.id.equals(designId) & tbl.userId.equals(userId),
          ))
        .go();
  }

  SavedDesign _mapRow(DesignRow row) {
    final Object? decoded = jsonDecode(row.bindingsJson);
    final Map<String, String> bindings = <String, String>{};
    if (decoded is Map<Object?, Object?>) {
      for (final MapEntry<Object?, Object?> entry in decoded.entries) {
        if (entry.key is String && entry.value is String) {
          bindings[entry.key as String] = entry.value as String;
        }
      }
    }
    return SavedDesign(
      id: row.id,
      userId: row.userId,
      title: row.title,
      templateId: row.templateId,
      templateVersion: row.templateVersion,
      revision: row.revision,
      bindings: Map<String, String>.unmodifiable(bindings),
      updatedAt: row.updatedAt,
    );
  }
}

class LocalConsentRepository implements ConsentRepository {
  LocalConsentRepository(this._db);

  final AppDatabase _db;

  @override
  Future<ConsentRecord?> getLatest(String userId) async {
    final ConsentRow? row = await (_db.select(_db.consentRows)
          ..where((ConsentRows tbl) => tbl.userId.equals(userId))
          ..orderBy(<OrderingTerm Function(ConsentRows)>[
            (ConsentRows tbl) => OrderingTerm.desc(tbl.grantedAt),
          ])
          ..limit(1))
        .getSingleOrNull();
    if (row == null) {
      return null;
    }
    return ConsentRecord(
      id: row.id,
      userId: row.userId,
      policyVersion: row.policyVersion,
      purpose: row.purpose,
      grantedAt: row.grantedAt,
      withdrawnAt: row.withdrawnAt,
    );
  }

  @override
  Future<ConsentRecord> grantConsent(String userId) async {
    final DateTime now = DateTime.now().toUtc();
    final String id = 'c_${now.microsecondsSinceEpoch}';
    await _db.into(_db.consentRows).insert(
          ConsentRowsCompanion.insert(
            id: id,
            userId: userId,
            policyVersion: ConsentRepository.currentPolicyVersion,
            purpose: ConsentRepository.corePurpose,
            grantedAt: now,
          ),
        );
    return ConsentRecord(
      id: id,
      userId: userId,
      policyVersion: ConsentRepository.currentPolicyVersion,
      purpose: ConsentRepository.corePurpose,
      grantedAt: now,
    );
  }

  @override
  Future<ConsentRecord> withdrawConsent(String userId) async {
    final ConsentRecord? latest = await getLatest(userId);
    final DateTime now = DateTime.now().toUtc();
    if (latest == null) {
      throw const NotFoundAppError('consent_not_found');
    }
    await (_db.update(_db.consentRows)
          ..where(
            (ConsentRows tbl) =>
                tbl.id.equals(latest.id) & tbl.userId.equals(userId),
          ))
        .write(ConsentRowsCompanion(withdrawnAt: Value<DateTime?>(now)));
    return ConsentRecord(
      id: latest.id,
      userId: latest.userId,
      policyVersion: latest.policyVersion,
      purpose: latest.purpose,
      grantedAt: latest.grantedAt,
      withdrawnAt: now,
    );
  }
}

class LocalSessionWipeService implements SessionWipeService {
  LocalSessionWipeService(this._db);

  final AppDatabase _db;

  @override
  Future<void> wipeAllUserData() => _db.wipeAllUserData();
}
