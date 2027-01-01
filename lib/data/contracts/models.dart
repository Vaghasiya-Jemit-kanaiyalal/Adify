import 'package:postermint_renderer/postermint_renderer.dart';

import '../../core/l10n/app_strings.dart';

/// Authenticated or local guest user identifier.
/// In Phase 4, Supabase OTP replaces the local guest session ID.
class UserProfile {
  const UserProfile({
    required this.userId,
    required this.displayName,
    required this.phone,
    required this.language,
    required this.updatedAt,
  });

  final String userId;
  final String displayName;
  final String phone;
  final AppLanguage language;
  final DateTime updatedAt;
}

/// Fast-food business profile bound into templates.
class BusinessProfile {
  const BusinessProfile({
    required this.id,
    required this.userId,
    required this.name,
    required this.tagline,
    required this.phone,
    required this.address,
    required this.updatedAt,
  });

  final String id;
  final String userId;
  final String name;
  final String tagline;
  final String phone;
  final String address;
  final DateTime updatedAt;
}

/// Versioned India DPDP consent record (`consents` table mirror).
class ConsentRecord {
  const ConsentRecord({
    required this.id,
    required this.userId,
    required this.policyVersion,
    required this.purpose,
    required this.grantedAt,
    this.withdrawnAt,
  });

  final String id;
  final String userId;
  final String policyVersion;
  final String purpose;
  final DateTime grantedAt;
  final DateTime? withdrawnAt;

  bool get isActive => withdrawnAt == null;
}

/// Template metadata + validated immutable pure-Dart schema.
class TemplateCatalogItem {
  const TemplateCatalogItem({
    required this.id,
    required this.title,
    required this.category,
    required this.format,
    required this.version,
    required this.isPremium,
    required this.schema,
  });

  final String id;
  final String title;
  final String category;
  final String format;
  final int version;
  final bool isPremium;
  final TemplateSchema schema;
}

/// Saved offline design linked to a pinned `(templateId, templateVersion)`.
class SavedDesign {
  const SavedDesign({
    required this.id,
    required this.userId,
    required this.title,
    required this.templateId,
    required this.templateVersion,
    required this.revision,
    required this.bindings,
    required this.updatedAt,
  });

  final String id;
  final String userId;
  final String title;
  final String templateId;
  final int templateVersion;
  final int revision;
  final Map<String, String> bindings;
  final DateTime updatedAt;
}

enum PlanTier { free, pro }

/// Server-authoritative entitlement record (`entitlements` table mirror).
/// Never mutated locally to grant Pro access.
class EntitlementInfo {
  const EntitlementInfo({
    required this.plan,
    required this.status,
    this.expiresAt,
  });

  const EntitlementInfo.free()
      : plan = PlanTier.free,
        status = 'inactive',
        expiresAt = null;

  final PlanTier plan;
  final String status;
  final DateTime? expiresAt;

  bool get isPro =>
      plan == PlanTier.pro &&
      status == 'active' &&
      (expiresAt == null || expiresAt!.isAfter(DateTime.now().toUtc()));
}

enum FeedbackKind {
  feedback('feedback'),
  proInterest('pro_interest');

  const FeedbackKind(this.wireValue);
  final String wireValue;
}

enum FeedbackCategory {
  general('general'),
  bug('bug'),
  feature('feature'),
  template('template'),
  proInterest('pro_interest');

  const FeedbackCategory(this.wireValue);
  final String wireValue;
}

enum FeedbackDeliveryStatus {
  sent,
  backendUnavailable,
  failed,
}

/// Strictly bounded private submission routed to the owner-only backend inbox.
class FeedbackSubmission {
  const FeedbackSubmission({
    required this.kind,
    required this.category,
    required this.message,
    required this.language,
    this.contact,
  });

  static const int maxMessageLength = 500;
  static const int maxContactLength = 100;

  final FeedbackKind kind;
  final FeedbackCategory category;
  final String message;
  final AppLanguage language;
  final String? contact;
}

