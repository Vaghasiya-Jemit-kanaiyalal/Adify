import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/poster_mint_ui.dart';
import '../../data/contracts/models.dart';
import '../profile/feedback_sheet.dart';

/// Phase 5 Billing & Entitlement screen.
/// Entitlements are strictly server-written and verified with Google Play via
/// the `verify-purchase` Edge Function (`S-01`, `S-02`).
class BillingScreen extends ConsumerWidget {
  const BillingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppStrings strings = ref.watch(appStringsProvider);
    final AsyncValue<EntitlementInfo> entitlementAsync =
        ref.watch(entitlementProvider);

    return Scaffold(
      backgroundColor: AppTheme.surfaceSubtle,
      appBar: AppBar(title: const Text('GO Poster Pro')),
      body: entitlementAsync.when(
        data: (EntitlementInfo info) => ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: <Widget>[
            Container(
              padding: const EdgeInsets.all(AppSpacing.xl),
              decoration: BoxDecoration(
                color: info.isPro ? AppTheme.success : AppTheme.surfaceStage,
                borderRadius: BorderRadius.circular(AppRadii.card),
                boxShadow: const <BoxShadow>[
                  BoxShadow(
                    color: Color(0x1F0F172A),
                    blurRadius: 18,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0x2EFFFFFF),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: const Color(0x40FFFFFF)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const Icon(
                          Icons.auto_awesome,
                          size: 13,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          info.isPro ? 'PRO ACTIVE' : 'FREE PLAN',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    info.isPro
                        ? 'GO Poster Pro Unlocked'
                        : 'Upgrade to GO Poster Pro',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs + 2),
                  Text(
                    info.isPro
                        ? 'Watermark-free 300 DPI exports & premium templates unlocked.'
                        : 'Watermark-free 300 DPI exports, HD flat-lay mockups, and all premium templates.',
                    style: const TextStyle(
                      color: Color(0xFFCBD5E1),
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                  if (!info.isPro) ...<Widget>[
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: <Widget>[
                        const Text(
                          '₹30',
                          style: TextStyle(
                            color: Color(0xFFFACC15),
                            fontSize: 32,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.6,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            strings.proPriceNote,
                            style: const TextStyle(
                              color: Color(0xFFE2E8F0),
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (info.expiresAt != null) ...<Widget>[
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      'Renews / expires: ${info.expiresAt!.toIso8601String().split('T').first}',
                      style: const TextStyle(
                        color: Color(0xFFE2E8F0),
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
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
                        Icons.verified_outlined,
                        color: AppTheme.brandBlue,
                        size: 20,
                      ),
                    ),
                    title: const Text(
                      'Server-verified Play Billing',
                      style:
                          TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                    subtitle: const Text(
                      'Purchases are verified and acknowledged with Google Play server-side within 3 days.',
                    ),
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
                        Icons.info_outline_rounded,
                        color: AppTheme.brandBlue,
                        size: 20,
                      ),
                    ),
                    title: const Text(
                      'Subscription management',
                      style:
                          TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                    ),
                    subtitle: const Text(
                      'Cancel anytime in Google Play → Payments & subscriptions. Deleting your account does not auto-cancel Play Billing.',
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            if (info.isPro)
              ElevatedButton(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Manage your subscription inside Google Play → Payments & subscriptions.',
                      ),
                    ),
                  );
                },
                child: const Text('Manage on Google Play'),
              )
            else
              ElevatedButton.icon(
                onPressed: () => showFeedbackSheet(
                  context,
                  kind: FeedbackKind.proInterest,
                  initialMessage: strings.proInterestDefaultMessage,
                ),
                icon: const Icon(Icons.thumb_up_alt_outlined, size: 18),
                label: Text(
                  '${strings.proInterestCta} — ${strings.proPriceShort}',
                ),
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
