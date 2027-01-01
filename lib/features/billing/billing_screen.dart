import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../core/l10n/app_strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/poster_mint_ui.dart';
import '../../data/contracts/models.dart';

/// Phase 5 Billing & Entitlement screen.
/// Entitlements are strictly server-written and verified with Google Play via
/// the `verify-purchase` Edge Function (`S-01`, `S-02`).
class BillingScreen extends ConsumerStatefulWidget {
  const BillingScreen({super.key});

  @override
  ConsumerState<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends ConsumerState<BillingScreen> {
  bool _interestSentThisVisit = false;

  Future<void> _onInterestedTapped(AppStrings strings) async {
    // Prevent accidental multi-tap spam in the same visit while still sending
    // the private ping silently in the background.
    if (!_interestSentThisVisit) {
      _interestSentThisVisit = true;
      unawaited(
        ref
            .read(feedbackRepositoryProvider)
            .submit(
              FeedbackSubmission(
                kind: FeedbackKind.proInterest,
                category: FeedbackCategory.proInterest,
                message:
                    'A user tapped "I am Interested" for GO Poster Pro (₹30/month).',
                language: strings.language,
              ),
            )
            .catchError((_) => FeedbackDeliveryStatus.failed),
      );
    }

    if (!mounted) {
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.card),
        ),
        contentPadding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.xl,
          AppSpacing.xl,
          AppSpacing.md,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 54,
              height: 54,
              decoration: const BoxDecoration(
                color: AppTheme.successSoft,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_rounded,
                color: AppTheme.success,
                size: 30,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              strings.proInterestThanksTitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppTheme.inkPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              strings.proInterestThanksBody,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: AppTheme.inkMuted,
                height: 1.35,
              ),
            ),
          ],
        ),
        actions: <Widget>[
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(strings.doneLabel),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings strings = ref.watch(appStringsProvider);
    final AsyncValue<EntitlementInfo> entitlementAsync =
        ref.watch(entitlementProvider);

    return Scaffold(
      backgroundColor: AppTheme.surfaceSubtle,
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Image.asset(
              'assets/images/logo.png',
              height: 28,
              fit: BoxFit.contain,
              semanticLabel: strings.appName,
              errorBuilder: (_, __, ___) => Text(
                strings.appName,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.inkPrimary,
                ),
              ),
            ),
            const SizedBox(width: 8),
            // Subtle highlighted premium "PRO" pill badge beside the logo.
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: <Color>[
                    Color(0xFF0F172A),
                    Color(0xFF1E3A8A),
                  ],
                ),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: const Color(0x99FBBF24),
                  width: 1.0,
                ),
                boxShadow: const <BoxShadow>[
                  BoxShadow(
                    color: Color(0x2EF59E0B),
                    blurRadius: 8,
                    offset: Offset(0, 1),
                  ),
                ],
              ),
              child: const Text(
                'PRO',
                style: TextStyle(
                  color: Color(0xFFFDE68A),
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.0,
                ),
              ),
            ),
          ],
        ),
      ),
      body: entitlementAsync.when(
        data: (EntitlementInfo info) => ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.lg,
            AppSpacing.md,
            AppSpacing.lg,
            AppSpacing.xl,
          ),
          children: <Widget>[
            // Premium midnight-royal hero card with subtle sweeping glow + crown.
            Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: info.isPro
                      ? const <Color>[
                          Color(0xFF064E3B),
                          Color(0xFF065F46),
                          Color(0xFF047857),
                        ]
                      : const <Color>[
                          Color(0xFF050B1C),
                          Color(0xFF0A1636),
                          Color(0xFF113183),
                        ],
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: info.isPro
                      ? const Color(0x5534D399)
                      : const Color(0x4060A5FA),
                  width: 1.1,
                ),
                boxShadow: const <BoxShadow>[
                  BoxShadow(
                    color: Color(0x330F172A),
                    blurRadius: 22,
                    offset: Offset(0, 10),
                  ),
                ],
              ),
              child: Stack(
                children: <Widget>[
                  const Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(painter: _ProHeroBackdropPainter()),
                    ),
                  ),
                  if (!info.isPro)
                    const Positioned(
                      top: 26,
                      right: 14,
                      child: IgnorePointer(
                        child: SizedBox(
                          width: 96,
                          height: 92,
                          child: CustomPaint(painter: _GoldenCrownPainter()),
                        ),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0x28FFFFFF),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: const Color(0x38FFFFFF),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              const Icon(
                                Icons.auto_awesome,
                                size: 13,
                                color: Color(0xFFFDE68A),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                info.isPro ? 'PRO ACTIVE' : 'FREE PLAN',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.6,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Padding(
                          padding: const EdgeInsets.only(right: 84),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                info.isPro ? 'Active plan' : 'Upgrade to',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                  height: 1.15,
                                ),
                              ),
                              const SizedBox(height: 2),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: RichText(
                                  text: TextSpan(
                                    style: const TextStyle(
                                      fontSize: 27,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: -0.5,
                                      height: 1.1,
                                    ),
                                    children: <TextSpan>[
                                      const TextSpan(
                                        text: 'GO Poster ',
                                        style: TextStyle(color: Colors.white),
                                      ),
                                      TextSpan(
                                        text: 'Pro',
                                        style: TextStyle(
                                          color: info.isPro
                                              ? const Color(0xFF6EE7B7)
                                              : const Color(0xFF60A5FA),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        Padding(
                          padding: const EdgeInsets.only(right: 36),
                          child: Text(
                            info.isPro
                                ? 'Watermark-free 300 DPI exports & premium templates unlocked.'
                                : 'Watermark-free 300 DPI exports, HD flat-lay mockups, and all premium templates.',
                            style: const TextStyle(
                              color: Color(0xFFDDE7F7),
                              fontSize: 12.5,
                              height: 1.4,
                            ),
                          ),
                        ),
                        if (!info.isPro) ...<Widget>[
                          const SizedBox(height: 18),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 11,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0x8A071024),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: const Color(0x4560A5FA),
                                width: 1,
                              ),
                            ),
                            child: Row(
                              children: <Widget>[
                                const Text(
                                  '₹30',
                                  style: TextStyle(
                                    color: Color(0xFFFACC15),
                                    fontSize: 26,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -0.5,
                                  ),
                                ),
                                Container(
                                  height: 24,
                                  width: 1,
                                  margin: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  color: const Color(0x45FFFFFF),
                                ),
                                Expanded(
                                  child: Text(
                                    strings.proPriceNote,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      height: 1.25,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        if (info.expiresAt != null) ...<Widget>[
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            'Valid until: ${info.expiresAt!.toIso8601String().split('T').first}',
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
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            SoftCard(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md + 2,
                vertical: AppSpacing.md,
              ),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(
                      color: AppTheme.brandBlueSoft,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.verified_outlined,
                      color: AppTheme.brandBlue,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Server-verified Play Billing',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.inkPrimary,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Purchases are verified and acknowledged with Google Play server-side within 3 days.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppTheme.inkMuted,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.sm + 2),
            SoftCard(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md + 2,
                vertical: AppSpacing.md,
              ),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 44,
                    height: 44,
                    decoration: const BoxDecoration(
                      color: AppTheme.brandBlueSoft,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.high_quality_outlined,
                      color: AppTheme.brandBlue,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Watermark-free 300 DPI Exports',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.inkPrimary,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Export crisp PNG, PDF, and studio flat-lay mockups with zero watermark.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppTheme.inkMuted,
                            height: 1.35,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xl),
            if (!info.isPro)
              DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: const <BoxShadow>[
                    BoxShadow(
                      color: Color(0x402563EB),
                      blurRadius: 16,
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.brandBlue,
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 52),
                    shape: const StadiumBorder(),
                    elevation: 0,
                  ),
                  onPressed: () => _onInterestedTapped(strings),
                  icon: const Icon(Icons.thumb_up_alt_outlined, size: 19),
                  label: Text(
                    '${strings.proInterestCta} — ${strings.proPriceShort}',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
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

class _ProHeroBackdropPainter extends CustomPainter {
  const _ProHeroBackdropPainter();

  @override
  void paint(Canvas canvas, Size size) {
    // Soft royal blue radial glow behind the crown.
    final Paint topGlow = Paint()
      ..shader = const RadialGradient(
        colors: <Color>[Color(0x552563EB), Color(0x002563EB)],
      ).createShader(
        Rect.fromCircle(
          center: Offset(size.width * 0.88, size.height * 0.28),
          radius: size.width * 0.52,
        ),
      );
    canvas.drawRect(Offset.zero & size, topGlow);

    // Subtle top-left luminous sheen.
    final Paint leftArc = Paint()
      ..shader = const RadialGradient(
        colors: <Color>[Color(0x443B82F6), Color(0x003B82F6)],
      ).createShader(
        Rect.fromCircle(
          center: Offset(size.width * 0.02, size.height * 0.0),
          radius: size.width * 0.44,
        ),
      );
    canvas.drawRect(Offset.zero & size, leftArc);

    // Crisp faint sweeping wave curve for an upscale luxury card finish.
    final Path wave = Path()
      ..moveTo(size.width * 0.42, 0)
      ..quadraticBezierTo(
        size.width * 0.65,
        size.height * 0.42,
        size.width,
        size.height * 0.58,
      )
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawPath(
      wave,
      Paint()..color = const Color(0x10FFFFFF),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _GoldenCrownPainter extends CustomPainter {
  const _GoldenCrownPainter();

  @override
  void paint(Canvas canvas, Size size) {
    // Burst rays above the crown.
    final Paint rayPaint = Paint()
      ..color = const Color(0xFFFDE047)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    final Offset rayOrigin = Offset(size.width * 0.62, size.height * 0.20);
    canvas.drawLine(
      rayOrigin + const Offset(-10, -14),
      rayOrigin + const Offset(-6, -3),
      rayPaint,
    );
    canvas.drawLine(
      rayOrigin + const Offset(2, -16),
      rayOrigin + const Offset(1, -4),
      rayPaint,
    );
    canvas.drawLine(
      rayOrigin + const Offset(15, -9),
      rayOrigin + const Offset(7, 0),
      rayPaint,
    );

    canvas.save();
    canvas.translate(size.width * 0.52, size.height * 0.58);
    canvas.rotate(0.22);

    final Path body = Path()
      ..moveTo(-29, 14)
      ..lineTo(-34, -13)
      ..lineTo(-14, 0)
      ..lineTo(0, -22)
      ..lineTo(14, 0)
      ..lineTo(34, -13)
      ..lineTo(29, 14)
      ..quadraticBezierTo(0, 22, -29, 14)
      ..close();

    // Soft golden ambient halo behind the crown.
    canvas.drawPath(
      body,
      Paint()
        ..color = const Color(0x45F59E0B)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );

    canvas.drawPath(
      body,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            Color(0xFFFFF3B0),
            Color(0xFFFFC82E),
            Color(0xFFD97706),
          ],
        ).createShader(const Rect.fromLTWH(-34, -22, 68, 44)),
    );

    // Subtle rim band along base of crown.
    final Paint band = Paint()
      ..color = const Color(0xFFFDE68A)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;
    final Path bandPath = Path()
      ..moveTo(-27, 10)
      ..quadraticBezierTo(0, 18, 27, 10);
    canvas.drawPath(bandPath, band);

    // Three pearl tips.
    final Paint pearl = Paint()
      ..shader = const RadialGradient(
        colors: <Color>[Color(0xFFFFFFFF), Color(0xFFFACC15), Color(0xFFD97706)],
      ).createShader(const Rect.fromLTWH(-38, -28, 76, 30));
    canvas.drawCircle(const Offset(-34, -14), 4.0, pearl);
    canvas.drawCircle(const Offset(0, -23), 4.6, pearl);
    canvas.drawCircle(const Offset(34, -14), 4.0, pearl);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
