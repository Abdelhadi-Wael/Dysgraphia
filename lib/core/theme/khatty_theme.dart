import 'package:material_ui/material_ui.dart';

/// Color tokens extracted from the Khatty (خَطّي) Figma Design System.
abstract final class KhattyColors {
  // Surfaces & canvas
  static const creamBg = Color(0xFFFDF9F3);
  static const childPaper = Color(0xFFFFF8EC);
  static const canvasPaper = Color(0xFFFFFDF7);
  static const canvasGuide = Color(0xFF7FA6E6);
  static const canvasInk = Color(0xFF1F3A5F);
  static const surfaceApp = Color(0xFFF5F7FA);
  static const surfaceCard = Color(0xFFFFFFFF);
  static const surfaceBorder = Color(0xFFDFE5EC);
  static const surfaceScrim = Color(0xFF14263A);

  // Text
  static const childInk = Color(0xFF1F3A5F);
  static const textPrimary = Color(0xFF14263A);
  static const textMuted = Color(0xFF5A6B7D);
  static const textOnPrimary = Color(0xFFFFFFFF);

  // Brand & accents
  static const primary = Color(0xFF2F73DA);
  static const primaryDark = Color(0xFF1E4FA8);
  static const primarySoft = Color(0xFFE6EFFD);

  static const star = Color(0xFFFFC83D);
  static const starSoft = Color(0xFFFFF2CC);

  static const success = Color(0xFF2E9E6B);
  static const successSoft = Color(0xFFDDF3E8);

  static const amber = Color(0xFFF0993A);
  static const amberSoft = Color(0xFFFDEBD3);

  static const pastelPeach = Color(0xFFFFE8D6);
  static const pastelMint = Color(0xFFDDF7E8);
  static const pastelMintStrong = Color(0xFF2FB67C);
  static const pastelSky = Color(0xFFE0F2FE);
  static const pastelSkyStrong = Color(0xFF2E9BE6);
  static const pastelLavender = Color(0xFFEFE6FD);
  static const pastelLavenderStrong = Color(0xFF8056E0);

  static const parentNavy = Color(0xFF1E293B);

  static const lavender = Color(0xFF7C4DFF);
  static const lavenderSoft = Color(0xFFECE4FF);

  // Child illustration / card accents
  static const childSky = Color(0xFFD9EAFF);
  static const childRiver = Color(0xFF8CCBE6);
  static const childHill = Color(0xFFBFE3C0);
  static const childHillDark = Color(0xFF9CD0A4);
  static const childWood = Color(0xFFC99A5B);

  // Risk / status badges
  static const riskMild = Color(0xFF2E9E6B);
  static const riskMildSoft = Color(0xFFDDF3E8);
  static const riskModerate = Color(0xFFC77A12);
  static const riskModerateSoft = Color(0xFFFCEBCF);
  static const riskHigh = Color(0xFFC2453F);
  static const riskHighSoft = Color(0xFFFBE3E1);

  // Shadows
  static const navShadow = Color(0x1A1F293B);
  static const cardShadow = Color(0x121F293B);
}

/// Corner radii from the Khatty Figma Design System.
abstract final class KhattyRadii {
  static const double clinical = 12;
  static const double card = 16;
  static const double canvas = 20;
  static const double childCard = 28;
  static const double childButton = 32;
}

/// Motion durations and curves from the Khatty Figma Design System.
abstract final class KhattyMotion {
  static const fast = Duration(milliseconds: 150);
  static const normal = Duration(milliseconds: 250);
  static const slow = Duration(milliseconds: 400);
  static const celebrate = Duration(milliseconds: 800);

  static const easeOut = Curves.easeOutCubic;
  static const bounce = Curves.easeOutBack;
}

/// Builds the Material 3 [ThemeData] styled with Khatty tokens and Cairo font.
abstract final class KhattyTheme {
  static const fontFamily = 'Cairo';

  static ThemeData build(Brightness brightness) {
    final isLight = brightness == Brightness.light;
    final scheme = isLight
        ? const ColorScheme.light(
            primary: KhattyColors.primary,
            onPrimary: KhattyColors.textOnPrimary,
            primaryContainer: KhattyColors.primarySoft,
            onPrimaryContainer: KhattyColors.primaryDark,
            secondary: KhattyColors.success,
            onSecondary: Colors.white,
            secondaryContainer: KhattyColors.successSoft,
            onSecondaryContainer: Color(0xFF165B3B),
            tertiary: KhattyColors.amber,
            onTertiary: Colors.white,
            tertiaryContainer: KhattyColors.amberSoft,
            onTertiaryContainer: Color(0xFF7A4708),
            error: KhattyColors.riskHigh,
            onError: Colors.white,
            errorContainer: KhattyColors.riskHighSoft,
            onErrorContainer: Color(0xFF7F1F1B),
            surface: KhattyColors.creamBg,
            onSurface: KhattyColors.childInk,
            onSurfaceVariant: KhattyColors.textMuted,
            surfaceContainerLowest: KhattyColors.surfaceCard,
            surfaceContainerLow: KhattyColors.childPaper,
            surfaceContainer: KhattyColors.surfaceApp,
            surfaceContainerHigh: KhattyColors.primarySoft,
            surfaceContainerHighest: Color(0xFFE8EEF5),
            outline: KhattyColors.surfaceBorder,
            outlineVariant: KhattyColors.surfaceBorder,
            shadow: KhattyColors.navShadow,
            scrim: KhattyColors.surfaceScrim,
          )
        : ColorScheme.fromSeed(
            seedColor: KhattyColors.primary,
            brightness: Brightness.dark,
          );

    final baseText =
        (isLight
                ? Typography.material2021().black
                : Typography.material2021().white)
            .apply(
              fontFamily: fontFamily,
              bodyColor: scheme.onSurface,
              displayColor: scheme.onSurface,
            );

    final textTheme = baseText.copyWith(
      displaySmall: baseText.displaySmall?.copyWith(
        fontSize: 36,
        fontWeight: FontWeight.w700,
        height: 1.25,
      ),
      headlineLarge: baseText.headlineLarge?.copyWith(
        fontSize: 32,
        fontWeight: FontWeight.w700,
        height: 1.35,
      ),
      headlineMedium: baseText.headlineMedium?.copyWith(
        fontSize: 28,
        fontWeight: FontWeight.w700,
        height: 1.3,
      ),
      headlineSmall: baseText.headlineSmall?.copyWith(
        fontSize: 24,
        fontWeight: FontWeight.w700,
        height: 1.35,
      ),
      titleLarge: baseText.titleLarge?.copyWith(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        height: 1.35,
      ),
      titleMedium: baseText.titleMedium?.copyWith(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        height: 1.4,
      ),
      titleSmall: baseText.titleSmall?.copyWith(
        fontSize: 15,
        fontWeight: FontWeight.w600,
        height: 1.4,
      ),
      bodyLarge: baseText.bodyLarge?.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w400,
        height: 1.5,
      ),
      bodyMedium: baseText.bodyMedium?.copyWith(
        fontSize: 14,
        fontWeight: FontWeight.w400,
        height: 1.45,
      ),
      bodySmall: baseText.bodySmall?.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w500,
        height: 1.4,
        color: scheme.onSurfaceVariant,
      ),
      labelLarge: baseText.labelLarge?.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w600,
      ),
      labelMedium: baseText.labelMedium?.copyWith(
        fontSize: 13,
        fontWeight: FontWeight.w600,
      ),
      labelSmall: baseText.labelSmall?.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w500,
      ),
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: fontFamily,
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          color: scheme.onSurface,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        color: isLight ? KhattyColors.surfaceCard : null,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(KhattyRadii.card),
          side: BorderSide(
            color: isLight ? KhattyColors.surfaceBorder : scheme.outlineVariant,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: scheme.primary,
          foregroundColor: scheme.onPrimary,
          disabledBackgroundColor: KhattyColors.surfaceBorder,
          disabledForegroundColor: KhattyColors.textMuted,
          minimumSize: const Size(64, 52),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(KhattyRadii.childButton),
          ),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: isLight ? KhattyColors.surfaceCard : null,
          foregroundColor: KhattyColors.primaryDark,
          minimumSize: const Size(64, 52),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
          side: const BorderSide(color: KhattyColors.surfaceBorder, width: 1.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(KhattyRadii.childButton),
          ),
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: KhattyColors.primaryDark,
          textStyle: const TextStyle(
            fontFamily: fontFamily,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isLight ? KhattyColors.surfaceCard : null,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(KhattyRadii.clinical),
          borderSide: const BorderSide(color: KhattyColors.surfaceBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(KhattyRadii.clinical),
          borderSide: const BorderSide(color: KhattyColors.surfaceBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(KhattyRadii.clinical),
          borderSide: const BorderSide(color: KhattyColors.primary, width: 2),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return KhattyColors.primarySoft;
            }
            return isLight ? KhattyColors.surfaceCard : null;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return KhattyColors.primaryDark;
            }
            return KhattyColors.textMuted;
          }),
          side: WidgetStateProperty.all(
            const BorderSide(color: KhattyColors.surfaceBorder),
          ),
          shape: WidgetStateProperty.all(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(KhattyRadii.clinical),
            ),
          ),
          textStyle: WidgetStateProperty.all(
            const TextStyle(
              fontFamily: fontFamily,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: isLight ? KhattyColors.surfaceCard : null,
        selectedColor: KhattyColors.primarySoft,
        side: const BorderSide(color: KhattyColors.surfaceBorder),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(KhattyRadii.childButton),
        ),
        labelStyle: const TextStyle(
          fontFamily: fontFamily,
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: KhattyColors.childInk,
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: isLight ? KhattyColors.surfaceCard : null,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(KhattyRadii.childCard),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: KhattyColors.childInk,
        contentTextStyle: const TextStyle(
          fontFamily: fontFamily,
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: Colors.white,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(KhattyRadii.card),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 76,
        backgroundColor: KhattyColors.surfaceCard,
        indicatorColor: KhattyColors.primarySoft,
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(KhattyRadii.card),
        ),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            size: 26,
            color: selected ? KhattyColors.primaryDark : KhattyColors.textMuted,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontFamily: fontFamily,
            fontSize: 13,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? KhattyColors.primaryDark : KhattyColors.textMuted,
          );
        }),
      ),
      dividerTheme: const DividerThemeData(
        color: KhattyColors.surfaceBorder,
        thickness: 1,
      ),
    );
  }
}
