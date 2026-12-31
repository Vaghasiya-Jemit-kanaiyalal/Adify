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
    final ThemeData theme = Theme.of(context);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                const Icon(Icons.privacy_tip_outlined, color: AppTheme.brandIndigo),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    strings.privacyConsentTitle,
                    style: theme.textTheme.titleLarge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              strings.privacyConsentBody,
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.4),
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
