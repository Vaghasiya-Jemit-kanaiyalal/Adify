import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Wraps the app in a centered mobile phone viewport on wide desktop web
/// browsers so PosterMint always previews like a crisp mobile app screen.
/// Native Android/iOS builds and narrow mobile viewports render full screen.
class MobilePreviewFrame extends StatelessWidget {
  const MobilePreviewFrame({required this.child, super.key});

  final Widget child;

  static const double _phoneWidth = 390;
  static const double _phoneHeight = 844;
  static const double _breakpoint = 500;

  @override
  Widget build(BuildContext context) {
    if (!kIsWeb) {
      return child;
    }

    final MediaQueryData outer = MediaQuery.of(context);
    if (outer.size.width <= _breakpoint) {
      return child;
    }

    final double maxAvailableH =
        (outer.size.height - 64).clamp(520.0, _phoneHeight);
    final double screenHeight = maxAvailableH;
    final double screenWidth = _phoneWidth;

    return Directionality(
      textDirection: TextDirection.ltr,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.25),
            radius: 1.2,
            colors: <Color>[
              Color(0xFFF1F5F9),
              Color(0xFFE2E8F0),
            ],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F172A),
                  borderRadius: BorderRadius.circular(44),
                  border: Border.all(
                    color: const Color(0xFF334155),
                    width: 1.5,
                  ),
                  boxShadow: const <BoxShadow>[
                    BoxShadow(
                      color: Color(0x2E0F172A),
                      blurRadius: 44,
                      offset: Offset(0, 22),
                    ),
                  ],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(34),
                  child: SizedBox(
                    width: screenWidth,
                    height: screenHeight,
                    child: MediaQuery(
                      data: outer.copyWith(
                        size: Size(screenWidth, screenHeight - 44),
                        padding: EdgeInsets.zero,
                        viewPadding: EdgeInsets.zero,
                        viewInsets: EdgeInsets.zero,
                      ),
                      child: Column(
                        children: <Widget>[
                          Container(
                            height: 28,
                            width: double.infinity,
                            color: Colors.white,
                            alignment: Alignment.center,
                            child: Container(
                              width: 84,
                              height: 18,
                              decoration: BoxDecoration(
                                color: const Color(0xFF0F172A),
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                          Expanded(child: child),
                          Container(
                            height: 16,
                            width: double.infinity,
                            color: Colors.white,
                            alignment: Alignment.center,
                            child: Container(
                              width: 108,
                              height: 4,
                              decoration: BoxDecoration(
                                color: const Color(0xFFCBD5E1),
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'PosterMint • Mobile Preview (390×844)',
                style: TextStyle(
                  color: Color(0xFF64748B),
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  letterSpacing: 0.2,
                  decoration: TextDecoration.none,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
