import 'package:flutter/material.dart';

/// PosterMint Cool Minimalist Light Mode Design System:
/// - 8px grid spacing (`xs=4`, `sm=8`, `md=12`, `lg=16`, `xl=24`).
/// - Off-white canvas `#F8FAFC`, pure white cards `#FFFFFF`,
///   royal blue accent `#2563EB`, deep navy highlight `#0F172A`,
///   charcoal text `#0F172A`, muted slate `#64748B`, hairline `#E2E8F0`.
/// - Radii: 10–12 controls, 14–16 cards, 18 sheets.
class AppSpacing {
  const AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
}

class AppRadii {
  const AppRadii._();

  static const double control = 10;
  static const double card = 16;
  static const double sheet = 18;
}

class AppTheme {
  const AppTheme._();

  // Primary royal blue tokens
  static const Color brandBlue = Color(0xFF2563EB);
  static const Color brandBlueDeep = Color(0xFF1D4ED8);
  static const Color brandBlueSoft = Color(0xFFEFF6FF);
  static const Color brandBlueBorder = Color(0xFFBFDBFE);

  // Backwards-compatible aliases (all resolve to the royal blue system)
  static const Color brandIndigo = brandBlue;
  static const Color brandIndigoDeep = brandBlueDeep;
  static const Color brandIndigoSoft = brandBlueSoft;
  static const Color brandIndigoBorder = brandBlueBorder;

  // Neutral surfaces
  static const Color surfaceWhite = Color(0xFFFFFFFF);
  static const Color surfaceSubtle = Color(0xFFF8FAFC);
  static const Color surfaceTint = Color(0xFFF1F5F9);
  static const Color surfaceStage = Color(0xFF0F172A);
  static const Color surfaceDark = Color(0xFF0F172A);

  // Hairline borders
  static const Color borderSubtle = Color(0xFFE2E8F0);
  static const Color borderStrong = Color(0xFFCBD5E1);

  // Typography ink hierarchy
  static const Color inkPrimary = Color(0xFF0F172A);
  static const Color inkSecondary = Color(0xFF334155);
  static const Color inkMuted = Color(0xFF64748B);
  static const Color inkSubtle = Color(0xFF64748B);

  // Semantic accents
  static const Color danger = Color(0xFFDC2626);
  static const Color dangerSoft = Color(0xFFFEF2F2);
  static const Color success = Color(0xFF059669);
  static const Color successSoft = Color(0xFFECFDF5);

  /// Ultra-subtle soft elevation used on minimalist white cards.
  static const List<BoxShadow> cardShadow = <BoxShadow>[
    BoxShadow(
      color: Color(0x0A0F172A),
      blurRadius: 10,
      offset: Offset(0, 2),
    ),
  ];

  static BoxDecoration softCardDecoration({
    Color color = surfaceWhite,
    Color borderColor = borderSubtle,
    double radius = AppRadii.card,
  }) {
    return BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: borderColor, width: 1),
      boxShadow: cardShadow,
    );
  }

  static ThemeData light() {
    const ColorScheme scheme = ColorScheme(
      brightness: Brightness.light,
      primary: brandBlue,
      onPrimary: surfaceWhite,
      primaryContainer: brandBlueSoft,
      onPrimaryContainer: brandBlueDeep,
      secondary: Color(0xFF334155),
      onSecondary: surfaceWhite,
      secondaryContainer: surfaceTint,
      onSecondaryContainer: inkPrimary,
      tertiary: Color(0xFF3B82F6),
      onTertiary: surfaceWhite,
      error: danger,
      onError: surfaceWhite,
      surface: surfaceWhite,
      onSurface: inkPrimary,
      onSurfaceVariant: inkMuted,
      outline: borderStrong,
      outlineVariant: borderSubtle,
      surfaceContainerLowest: surfaceWhite,
      surfaceContainerLow: surfaceSubtle,
      surfaceContainer: surfaceTint,
      surfaceContainerHigh: borderSubtle,
      surfaceContainerHighest: borderStrong,
      inverseSurface: surfaceStage,
      onInverseSurface: surfaceWhite,
      inversePrimary: Color(0xFF93C5FD),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      fontFamily: 'NotoSans',
      fontFamilyFallback: const <String>[
        'NotoSansDevanagari',
        'NotoSansGujarati',
      ],
      scaffoldBackgroundColor: surfaceSubtle,
      dividerTheme: const DividerThemeData(
        color: borderSubtle,
        thickness: 1,
        space: 1,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: surfaceWhite,
        foregroundColor: inkPrimary,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: inkPrimary,
          fontSize: 19,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.35,
        ),
        iconTheme: IconThemeData(color: inkPrimary),
        shape: Border(bottom: BorderSide(color: borderSubtle)),
      ),
      textTheme: const TextTheme(
        headlineMedium: TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.w800,
          color: inkPrimary,
          letterSpacing: -0.6,
          height: 1.16,
        ),
        titleLarge: TextStyle(
          fontSize: 19,
          fontWeight: FontWeight.w700,
          color: inkPrimary,
          letterSpacing: -0.3,
        ),
        titleMedium: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: inkPrimary,
          letterSpacing: -0.1,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w400,
          color: inkSecondary,
          height: 1.4,
        ),
        bodySmall: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w500,
          color: inkMuted,
          height: 1.35,
        ),
      ),
      cardTheme: CardThemeData(
        color: surfaceWhite,
        surfaceTintColor: Colors.transparent,
        elevation: 0.6,
        shadowColor: const Color(0x140F172A),
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.card),
          side: const BorderSide(color: borderSubtle, width: 1),
        ),
      ),
      listTileTheme: const ListTileThemeData(
        iconColor: brandBlue,
        textColor: inkPrimary,
        subtitleTextStyle: TextStyle(fontSize: 12, color: inkMuted),
        contentPadding: EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.xs,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: brandBlue,
          foregroundColor: surfaceWhite,
          disabledBackgroundColor: borderSubtle,
          disabledForegroundColor: inkSubtle,
          elevation: 0,
          shadowColor: Colors.transparent,
          minimumSize: const Size(48, 46),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.05,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.control),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: inkPrimary,
          backgroundColor: surfaceWhite,
          side: const BorderSide(color: borderSubtle, width: 1),
          minimumSize: const Size(48, 46),
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.control),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: brandBlue,
          textStyle: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadii.control),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: surfaceWhite,
        selectedColor: brandBlue,
        disabledColor: surfaceSubtle,
        showCheckmark: false,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        labelStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: inkSecondary,
        ),
        secondaryLabelStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: surfaceWhite,
        ),
        side: const BorderSide(color: borderSubtle, width: 1),
        shape: const StadiumBorder(),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith<Color>(
            (Set<WidgetState> states) => states.contains(WidgetState.selected)
                ? brandBlue
                : surfaceWhite,
          ),
          foregroundColor: WidgetStateProperty.resolveWith<Color>(
            (Set<WidgetState> states) => states.contains(WidgetState.selected)
                ? surfaceWhite
                : inkSecondary,
          ),
          side: const WidgetStatePropertyAll<BorderSide>(
            BorderSide(color: borderSubtle),
          ),
          shape: WidgetStatePropertyAll<OutlinedBorder>(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadii.control),
            ),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surfaceWhite,
        labelStyle: const TextStyle(color: inkMuted, fontSize: 13),
        floatingLabelStyle: const TextStyle(
          color: brandBlue,
          fontWeight: FontWeight.w600,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md + 2,
          vertical: AppSpacing.md,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.control),
          borderSide: const BorderSide(color: borderSubtle),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.control),
          borderSide: const BorderSide(color: borderSubtle),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadii.control),
          borderSide: const BorderSide(color: brandBlue, width: 1.5),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: surfaceWhite,
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppRadii.sheet),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surfaceWhite,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.sheet),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: surfaceStage,
        contentTextStyle: const TextStyle(color: surfaceWhite, fontSize: 13),
        actionTextColor: const Color(0xFF93C5FD),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadii.control),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surfaceWhite,
        surfaceTintColor: Colors.transparent,
        indicatorColor: Colors.transparent,
        elevation: 0,
        height: 66,
        iconTheme: WidgetStateProperty.resolveWith<IconThemeData>(
          (Set<WidgetState> states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? brandBlue
                : inkSubtle,
            size: 22,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith<TextStyle>(
          (Set<WidgetState> states) => TextStyle(
            fontSize: 11,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
            color: states.contains(WidgetState.selected)
                ? brandBlue
                : inkSubtle,
          ),
        ),
      ),
    );
  }
}
