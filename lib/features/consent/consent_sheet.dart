import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';

/// Shows the localized EN/HI/GU India DPDP consent bottom sheet.
Future<bool> showDpdpConsentSheet(BuildContext context) async {
  final bool? accepted = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    builder: (BuildContext ctx) => const _DpdpConsentSheet(),
  );
  return accepted ?? false;
}

class _DpdpConsentSheet extends ConsumerWidget {
  const _DpdpConsentSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppStrings strings = ref.watch(appStringsProvider);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.md,
          AppSpacing.xl,
          AppSpacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: AppTheme.borderStrong,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: <Widget>[
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppTheme.brandBlueSoft,
                    borderRadius: BorderRadius.circular(AppRadii.control),
                  ),
                  child: const Icon(
                    Icons.privacy_tip_outlined,
                    color: AppTheme.brandBlue,
                    size: 20,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    strings.privacyConsentTitle,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              strings.privacyConsentBody,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppTheme.inkMuted,
                    height: 1.45,
                  ),
            ),
            const SizedBox(height: AppSpacing.xl),
            ElevatedButton(
              onPressed: () async {
                final String userId = ref.read(activeUserIdProvider);
                await ref.read(consentRepositoryProvider).grantConsent(userId);
                ref.invalidate(consentRecordProvider);
                if (context.mounted) {
                  Navigator.of(context).pop(true);
                }
              },
              child: Text(strings.acceptConsent),
            ),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(strings.cancelLabel),
            ),
          ],
        ),
      ),
    );
  }
}
