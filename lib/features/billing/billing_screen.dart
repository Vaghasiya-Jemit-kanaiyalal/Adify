import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../data/contracts/models.dart';

/// Phase 5 Billing & Entitlement screen.
/// Entitlements are strictly server-written and verified with Google Play via
/// the `verify-purchase` Edge Function (`S-01`, `S-02`).
class BillingScreen extends ConsumerWidget {
  const BillingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AsyncValue<EntitlementInfo> entitlementAsync =
        ref.watch(entitlementProvider);
    final ThemeData theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('PosterMint Pro')),
      body: entitlementAsync.when(
        data: (EntitlementInfo info) => ListView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          children: <Widget>[
            Card(
              color: info.isPro ? AppTheme.successSoft : AppTheme.surfaceWhite,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadii.control + 4),
                side: BorderSide(
                  color: info.isPro
                      ? const Color(0xFFA7F3D0)
                      : AppTheme.brandIndigoBorder,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      info.isPro ? 'Pro Active' : 'Free Plan',
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: info.isPro
                            ? AppTheme.success
                            : AppTheme.brandIndigoDeep,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      info.isPro
                          ? 'Watermark-free 300 DPI exports & premium templates unlocked.'
                          : 'Includes starter templates and offline editing with a small watermark on export.',
                      style: theme.textTheme.bodyMedium,
                    ),
                    if (info.expiresAt != null) ...<Widget>[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Renews / expires: ${info.expiresAt!.toIso8601String().split('T').first}',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            const ListTile(
              leading: Icon(Icons.verified_outlined, color: AppTheme.brandIndigo),
              title: Text('Server-verified Play Billing'),
              subtitle: Text(
                'Purchases are verified and acknowledged with Google Play server-side within 3 days.',
              ),
            ),
            const ListTile(
              leading: Icon(Icons.info_outline, color: AppTheme.brandIndigo),
              title: Text('Subscription management'),
              subtitle: Text(
                'Cancel anytime in Google Play → Payments & subscriptions. Deleting your account does not auto-cancel Play Billing.',
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            ElevatedButton(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Play Billing activates once production product IDs & Supabase backend are linked.',
                    ),
                  ),
                );
              },
              child: Text(info.isPro ? 'Manage on Google Play' : 'Upgrade to Pro'),
            ),
          ],
        ),
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => const Center(
          child: Text('Could not load subscription status.'),
        ),
      ),
    );
  }
}
