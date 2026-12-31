import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Crisp vector PosterMint leaf-sparkle mark (scales razor-sharp at any DPI).
class PosterMintLogoMark extends StatelessWidget {
  const PosterMintLogoMark({this.size = 28, super.key});

  final double size;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: const _LogoMarkPainter(),
    );
  }
}

class _LogoMarkPainter extends CustomPainter {
  const _LogoMarkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final double s = size.width;
    final Path leaf = Path()
      ..moveTo(s * 0.16, s * 0.84)
      ..cubicTo(s * 0.14, s * 0.42, s * 0.42, s * 0.14, s * 0.84, s * 0.16)
      ..cubicTo(s * 0.86, s * 0.58, s * 0.58, s * 0.86, s * 0.16, s * 0.84)
      ..close();

    final Paint leafPaint = Paint()
      ..shader = ui.Gradient.linear(
        Offset(s * 0.14, s * 0.86),
        Offset(s * 0.86, s * 0.14),
        const <Color>[Color(0xFF0EA5E9), Color(0xFF2563EB)],
      );
    canvas.drawPath(leaf, leafPaint);

    // Subtle crisp leaf vein.
    final Path vein = Path()
      ..moveTo(s * 0.24, s * 0.76)
      ..quadraticBezierTo(s * 0.48, s * 0.48, s * 0.72, s * 0.28);
    canvas.drawPath(
      vein,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.72)
        ..style = PaintingStyle.stroke
        ..strokeWidth = s * 0.055
        ..strokeCap = StrokeCap.round,
    );

    // Accent sparkle dot top-left.
    final Path star = Path()
      ..moveTo(s * 0.24, s * 0.04)
      ..lineTo(s * 0.28, s * 0.15)
      ..lineTo(s * 0.39, s * 0.19)
      ..lineTo(s * 0.28, s * 0.23)
      ..lineTo(s * 0.24, s * 0.34)
      ..lineTo(s * 0.20, s * 0.23)
      ..lineTo(s * 0.09, s * 0.19)
      ..lineTo(s * 0.20, s * 0.15)
      ..close();
    canvas.drawPath(star, Paint()..color = const Color(0xFF38BDF8));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Pill-shaped outlined header control (globe icon + code + chevron down).
class LanguagePillButton extends StatelessWidget {
  const LanguagePillButton({
    required this.label,
    required this.onTap,
    super.key,
  });

  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final Widget pill = Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.surfaceWhite,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppTheme.borderSubtle, width: 1),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x080F172A),
            blurRadius: 6,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Icon(Icons.language, size: 15, color: AppTheme.inkMuted),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppTheme.inkPrimary,
              letterSpacing: 0.2,
            ),
          ),
          const SizedBox(width: 2),
          const Icon(
            Icons.keyboard_arrow_down_rounded,
            size: 16,
            color: AppTheme.inkMuted,
          ),
        ],
      ),
    );
    if (onTap == null) {
      return pill;
    }
    return InkWell(
      borderRadius: BorderRadius.circular(999),
      onTap: onTap,
      child: pill,
    );
  }
}

/// Minimalist white card with 1px `#E2E8F0` hairline, 16px radius, and ultra-subtle shadow.
class SoftCard extends StatelessWidget {
  const SoftCard({
    required this.child,
    this.padding,
    this.color = AppTheme.surfaceWhite,
    this.borderColor = AppTheme.borderSubtle,
    this.radius = AppRadii.card,
    this.onTap,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final Color color;
  final Color borderColor;
  final double radius;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final Widget content =
        padding == null ? child : Padding(padding: padding!, child: child);
    return Container(
      decoration: AppTheme.softCardDecoration(
        color: color,
        borderColor: borderColor,
        radius: radius,
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        color: Colors.transparent,
        child: onTap == null ? content : InkWell(onTap: onTap, child: content),
      ),
    );
  }
}

/// Clean section header with bold `#0F172A` title and optional right action link/meta.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    required this.title,
    this.actionLabel,
    this.onAction,
    this.metaLabel,
    super.key,
  });

  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  final String? metaLabel;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: <Widget>[
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        if (metaLabel != null)
          Text(
            metaLabel!,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: AppTheme.inkMuted,
            ),
          )
        else if (actionLabel != null && onAction != null)
          InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: onAction,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    actionLabel!,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.brandBlue,
                    ),
                  ),
                  const SizedBox(width: 2),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    size: 14,
                    color: AppTheme.brandBlue,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Frosted-glass pill badge for dark/photo hero banners (`backdrop-blur`).
class FrostedPillBadge extends StatelessWidget {
  const FrostedPillBadge({
    required this.icon,
    required this.label,
    super.key,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: const Color(0x38FFFFFF),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: const Color(0x4DFFFFFF), width: 1),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(icon, size: 13, color: Colors.white),
              const SizedBox(width: 5),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.15,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
