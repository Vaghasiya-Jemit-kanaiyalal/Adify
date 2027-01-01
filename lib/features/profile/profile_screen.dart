import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/poster_mint_ui.dart';
import '../../data/contracts/models.dart';
import '../consent/consent_sheet.dart';
import 'feedback_sheet.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _taglineCtrl = TextEditingController();
  final TextEditingController _phoneCtrl = TextEditingController();
  final TextEditingController _addressCtrl = TextEditingController();

  bool _hydrated = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _taglineCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  Future<void> _hydrate() async {
    if (_hydrated) {
      return;
    }
    _hydrated = true;
    final String userId = ref.read(activeUserIdProvider);
    final BusinessProfile? business =
        await ref.read(profileRepositoryProvider).getBusiness(userId);
    if (!mounted || business == null) {
      return;
    }
    setState(() {
      _nameCtrl.text = business.name;
      _taglineCtrl.text = business.tagline;
      _phoneCtrl.text = business.phone;
      _addressCtrl.text = business.address;
    });
  }

  Future<void> _saveProfile() async {
    final AppStrings strings = ref.read(appStringsProvider);
    final String userId = ref.read(activeUserIdProvider);
    final AppLanguage lang = ref.read(appLanguageProvider);

    final ConsentRecord? consent =
        await ref.read(consentRepositoryProvider).getLatest(userId);
    if (consent == null || !consent.isActive) {
      if (!mounted) {
        return;
      }
      final bool accepted = await showDpdpConsentSheet(context);
      if (!accepted) {
        return;
      }
    }

    await ref.read(profileRepositoryProvider).saveProfile(
          UserProfile(
            userId: userId,
            displayName: _nameCtrl.text,
            phone: _phoneCtrl.text,
            language: lang,
            updatedAt: DateTime.now().toUtc(),
          ),
        );
    await ref.read(profileRepositoryProvider).saveBusiness(
          BusinessProfile(
            id: 'biz_$userId',
            userId: userId,
            name: _nameCtrl.text,
            tagline: _taglineCtrl.text,
            phone: _phoneCtrl.text,
            address: _addressCtrl.text,
            updatedAt: DateTime.now().toUtc(),
          ),
        );
    ref.invalidate(userProfileProvider);
    ref.invalidate(businessProfileProvider);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(strings.savedMessage)),
      );
    }
  }

  Future<void> _confirmWipe() async {
    final AppStrings strings = ref.read(appStringsProvider);
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(strings.wipeConfirmTitle),
        content: Text(strings.wipeConfirmBody),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(strings.cancelLabel),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.danger),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(strings.deleteLabel),
          ),
        ],
      ),
    );
    if (confirmed != true) {
      return;
    }
    await ref.read(sessionWipeServiceProvider).wipeAllUserData();
    _nameCtrl.clear();
    _taglineCtrl.clear();
    _phoneCtrl.clear();
    _addressCtrl.clear();
    ref.invalidate(userProfileProvider);
    ref.invalidate(businessProfileProvider);
    ref.invalidate(myDesignsProvider);
    ref.invalidate(consentRecordProvider);
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings strings = ref.watch(appStringsProvider);
    final AppLanguage lang = ref.watch(appLanguageProvider);
    final ConsentRecord? consent =
        ref.watch(consentRecordProvider).valueOrNull;

    if (!_hydrated) {
      Future<void>.microtask(_hydrate);
    }

    return Scaffold(
      backgroundColor: AppTheme.surfaceSubtle,
      appBar: AppBar(title: Text(strings.navProfile)),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: <Widget>[
          SoftCard(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  strings.languageLabel,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.inkPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.sm,
                  children: AppLanguage.values
                      .map(
                        (AppLanguage option) => ChoiceChip(
                          label: Text(option.nativeLabel),
                          selected: option == lang,
                          onSelected: (_) {
                            ref.read(appLanguageProvider.notifier).state =
                                option;
                          },
                        ),
                      )
                      .toList(growable: false),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          SoftCard(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Text(
                  strings.businessDetails,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.inkPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: _nameCtrl,
                  decoration:
                      InputDecoration(labelText: strings.shopNameLabel),
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: _taglineCtrl,
                  decoration:
                      InputDecoration(labelText: strings.taglineLabel),
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: _phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(labelText: strings.phoneLabel),
                ),
                const SizedBox(height: AppSpacing.md),
                TextField(
                  controller: _addressCtrl,
                  decoration:
                      InputDecoration(labelText: strings.addressLabel),
                ),
                const SizedBox(height: AppSpacing.lg),
                ElevatedButton(
                  onPressed: _saveProfile,
                  child: Text(strings.saveProfile),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          SoftCard(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            child: Row(
              children: <Widget>[
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: (consent?.isActive ?? false)
                        ? AppTheme.successSoft
                        : AppTheme.brandBlueSoft,
                    borderRadius: BorderRadius.circular(AppRadii.control),
                  ),
                  child: Icon(
                    (consent?.isActive ?? false)
                        ? Icons.verified_user_outlined
                        : Icons.privacy_tip_outlined,
                    color: (consent?.isActive ?? false)
                        ? AppTheme.success
                        : AppTheme.brandBlue,
                    size: 20,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        strings.privacyConsentTitle,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.inkPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        (consent?.isActive ?? false)
                            ? strings.consentAccepted
                            : strings.consentPending,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.inkMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () async {
                    final String userId = ref.read(activeUserIdProvider);
                    if (consent?.isActive ?? false) {
                      await ref
                          .read(consentRepositoryProvider)
                          .withdrawConsent(userId);
                      ref.invalidate(consentRecordProvider);
                    } else {
                      await showDpdpConsentSheet(context);
                    }
                  },
                  child: Text(
                    (consent?.isActive ?? false)
                        ? strings.withdrawConsent
                        : strings.acceptConsent,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          SoftCard(
            child: Column(
              children: <Widget>[
                ListTile(
                  leading: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: AppTheme.brandBlueSoft,
                      borderRadius: BorderRadius.circular(AppRadii.control),
                    ),
                    child: const Icon(
                      Icons.phone_android_rounded,
                      color: AppTheme.brandBlue,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    strings.otpTitle,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  subtitle: Text(strings.otpComingSoonSubtitle),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.brandBlueSoft,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      strings.comingSoonBadge,
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.brandBlue,
                      ),
                    ),
                  ),
                  onTap: () => context.push('/auth'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: AppTheme.brandBlueSoft,
                      borderRadius: BorderRadius.circular(AppRadii.control),
                    ),
                    child: const Icon(
                      Icons.auto_awesome,
                      color: AppTheme.brandBlue,
                      size: 20,
                    ),
                  ),
                  title: const Text(
                    'GO Poster Pro',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(strings.proTileSubtitle),
                  trailing: const Icon(
                    Icons.chevron_right_rounded,
                    color: AppTheme.inkMuted,
                  ),
                  onTap: () => context.push('/billing'),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.danger,
              backgroundColor: AppTheme.dangerSoft,
              side: const BorderSide(color: Color(0xFFFECACA)),
            ),
            onPressed: _confirmWipe,
            icon: const Icon(Icons.logout_rounded, size: 18),
            label: Text(strings.signOutWipe),
          ),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.brandBlue,
              backgroundColor: AppTheme.surfaceWhite,
              side: const BorderSide(color: AppTheme.brandBlueBorder),
            ),
            onPressed: () => showFeedbackSheet(
              context,
              kind: FeedbackKind.feedback,
            ),
            icon: const Icon(Icons.feedback_outlined, size: 18),
            label: Text(strings.shareFeedback),
          ),
        ],
      ),
    );
  }
}
