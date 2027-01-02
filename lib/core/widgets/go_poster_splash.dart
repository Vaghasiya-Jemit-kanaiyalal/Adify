import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Ultra-lightweight launch animation (~0 KB extra assets):
/// reuses the already-bundled `watermark_icon.png` + `logo.png` with a pure
/// Flutter `CustomPainter` rotating halo & sparkles, then fades away and
/// unmounts completely so zero RAM/CPU is kept while using the app.
class GoPosterSplashOverlay extends StatefulWidget {
  const GoPosterSplashOverlay({
    required this.child,
    super.key,
  });

  final Widget child;

  @override
  State<GoPosterSplashOverlay> createState() => _GoPosterSplashOverlayState();
}

class _GoPosterSplashOverlayState extends State<GoPosterSplashOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  bool _removed = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1650),
    )..addStatusListener((AnimationStatus status) {
        if (status == AnimationStatus.completed && mounted) {
          setState(() => _removed = true);
        }
      });
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_removed) {
      return widget.child;
    }

    return Stack(
      children: <Widget>[
        widget.child,
        Positioned.fill(
          child: IgnorePointer(
            ignoring: _ctrl.value > 0.78,
            child: AnimatedBuilder(
              animation: _ctrl,
              builder: (BuildContext context, Widget? _) {
                final double t = _ctrl.value;
                // Smooth fade out during the last 24% of the animation.
                final double overlayOpacity = t < 0.76
                    ? 1.0
                    : (1.0 - ((t - 0.76) / 0.24)).clamp(0.0, 1.0);
                // Icon elastic pop-in during the first 35%.
                final double iconT = (t / 0.36).clamp(0.0, 1.0);
                final double iconScale =
                    0.72 + (0.28 * Curves.easeOutBack.transform(iconT));
                final double iconOpacity =
                    Curves.easeOut.transform((t / 0.20).clamp(0.0, 1.0));
                // Logo slide-up + fade-in between 18% and 48%.
                final double logoT = ((t - 0.16) / 0.32).clamp(0.0, 1.0);
                final double logoEase = Curves.easeOutCubic.transform(logoT);
                // Thin progress pill smoothly fills between 12% and 78%.
                final double barProgress =
                    Curves.easeInOut.transform(((t - 0.10) / 0.66).clamp(0.0, 1.0));

                return Opacity(
                  opacity: overlayOpacity,
                  child: DecoratedBox(
                    decoration: const BoxDecoration(
                      gradient: RadialGradient(
                        center: Alignment(0, -0.15),
                        radius: 1.05,
                        colors: <Color>[
                          Color(0xFFFFFFFF),
                          Color(0xFFEFF6FF),
                          AppTheme.surfaceSubtle,
                        ],
                      ),
                    ),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          SizedBox(
                            width: 156,
                            height: 156,
                            child: Stack(
                              alignment: Alignment.center,
                              children: <Widget>[
                                // Rotating royal-blue & golden halo arcs + orbiting sparkles.
                                CustomPaint(
                                  size: const Size(156, 156),
                                  painter: _SplashHaloPainter(progress: t),
                                ),
                                Opacity(
                                  opacity: iconOpacity,
                                  child: Transform.scale(
                                    scale: iconScale,
                                    child: Container(
                                      width: 96,
                                      height: 96,
                                      padding: const EdgeInsets.all(14),
                                      decoration: BoxDecoration(
                                        color: Colors.white,
                                        borderRadius: BorderRadius.circular(26),
                                        border: Border.all(
                                          color: const Color(0xFFDBEAFE),
                                          width: 1.2,
                                        ),
                                        boxShadow: const <BoxShadow>[
                                          BoxShadow(
                                            color: Color(0x1F2563EB),
                                            blurRadius: 24,
                                            offset: Offset(0, 10),
                                          ),
                                        ],
                                      ),
                                      child: Image.asset(
                                        'assets/images/watermark_icon.png',
                                        fit: BoxFit.contain,
                                        errorBuilder: (_, __, ___) => const Icon(
                                          Icons.auto_awesome,
                                          color: AppTheme.brandBlue,
                                          size: 40,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 18),
                          Opacity(
                            opacity: logoEase,
                            child: Transform.translate(
                              offset: Offset(0, (1.0 - logoEase) * 14),
                              child: Image.asset(
                                'assets/images/logo.png',
                                height: 36,
                                fit: BoxFit.contain,
                                errorBuilder: (_, __, ___) => const Text(
                                  'GO Poster',
                                  style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                    color: AppTheme.inkPrimary,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 22),
                          // Compact sleek loading bar.
                          Opacity(
                            opacity: logoEase,
                            child: Container(
                              width: 120,
                              height: 4,
                              decoration: BoxDecoration(
                                color: const Color(0xFFE2E8F0),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              alignment: Alignment.centerLeft,
                              child: FractionallySizedBox(
                                widthFactor: barProgress.clamp(0.08, 1.0),
                                child: Container(
                                  decoration: BoxDecoration(
                                    gradient: const LinearGradient(
                                      colors: <Color>[
                                        AppTheme.brandBlue,
                                        Color(0xFFFBBF24),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _SplashHaloPainter extends CustomPainter {
  const _SplashHaloPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double pulse = math.sin(progress * math.pi);

    // Subtle soft expanding ripple ring.
    final double rippleR = 54 + (progress * 22);
    canvas.drawCircle(
      center,
      rippleR,
      Paint()
        ..color = Color.fromRGBO(37, 99, 235, 0.14 * (1.0 - progress))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    // Outer thin guide ring.
    canvas.drawCircle(
      center,
      64,
      Paint()
        ..color = const Color(0x1F2563EB)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    final double baseAngle = progress * math.pi * 2.2;
    final Rect arcRect = Rect.fromCircle(center: center, radius: 64);

    // Primary royal-blue sweeping arc.
    canvas.drawArc(
      arcRect,
      baseAngle,
      math.pi * 0.65,
      false,
      Paint()
        ..color = AppTheme.brandBlue
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0
        ..strokeCap = StrokeCap.round,
    );

    // Counter golden-amber accent arc.
    canvas.drawArc(
      arcRect,
      baseAngle + math.pi,
      math.pi * 0.38,
      false,
      Paint()
        ..color = const Color(0xFFFBBF24)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0
        ..strokeCap = StrokeCap.round,
    );

    // Two orbiting 4-point sparkles.
    final Paint sparkGold = Paint()
      ..color = Color.fromRGBO(250, 204, 21, (0.45 + 0.55 * pulse).clamp(0, 1));
    final Paint sparkBlue = Paint()
      ..color = Color.fromRGBO(37, 99, 235, (0.35 + 0.55 * pulse).clamp(0, 1));

    final double a1 = baseAngle + 0.4;
    _drawStar(
      canvas,
      center + Offset(math.cos(a1) * 72, math.sin(a1) * 72),
      6.2 * (0.75 + 0.25 * pulse),
      sparkGold,
    );
    final double a2 = baseAngle + math.pi + 0.8;
    _drawStar(
      canvas,
      center + Offset(math.cos(a2) * 70, math.sin(a2) * 70),
      4.8 * (0.75 + 0.25 * pulse),
      sparkBlue,
    );
  }

  void _drawStar(Canvas canvas, Offset c, double r, Paint paint) {
    final double inner = r * 0.30;
    final Path path = Path()
      ..moveTo(c.dx, c.dy - r)
      ..quadraticBezierTo(c.dx + inner, c.dy - inner, c.dx + r, c.dy)
      ..quadraticBezierTo(c.dx + inner, c.dy + inner, c.dx, c.dy + r)
      ..quadraticBezierTo(c.dx - inner, c.dy + inner, c.dx - r, c.dy)
      ..quadraticBezierTo(c.dx - inner, c.dy - inner, c.dx, c.dy - r)
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _SplashHaloPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
