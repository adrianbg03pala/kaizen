import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

/// KAIZEN · Design System
///
/// Estilo claro con acento verde lima. Inspirado en apps de running
/// modernas: fondo blanco roto, tarjetas blancas, una sola acción en
/// verde por pantalla y un bloque oscuro que ancla la vista.
class AppTheme {
  // ============================================
  //  MARCA
  // ============================================
  /// Verde lima. Solo para la ACCIÓN PRINCIPAL de cada pantalla.
  static const Color lime = Color(0xFFC6F04A);
  static const Color limeDark = Color(0xFF2C3A05); // texto sobre lima
  static const Color limeSoft = Color(0xFFEEF9D2); // fondo de badges
  static const Color limeInk = Color(0xFF3B6D11); // texto sobre limeSoft

  /// Negro tinta. Titulares y el bloque destacado.
  static const Color ink = Color(0xFF14170F);

  // ============================================
  //  MODO CLARO
  // ============================================
  static const Color lightBg = Color(0xFFF4F6F1); // lienzo
  static const Color lightSurface = Color(0xFFFFFFFF); // tarjetas
  static const Color lightSurfaceAlt = Color(0xFFF4F6F1); // tarjetas suaves
  static const Color lightBorder = Color(0xFFE3E6DD);
  static const Color lightText = Color(0xFF14170F);
  static const Color lightTextSecondary = Color(0xFF6B7263);
  static const Color lightTextMuted = Color(0xFFA8AE9C);

  // ============================================
  //  MODO OSCURO
  // ============================================
  static const Color darkBg = Color(0xFF14170F);
  static const Color darkSurface = Color(0xFF1D2118);
  static const Color darkSurfaceAlt = Color(0xFF272C21);
  static const Color darkBorder = Color(0xFF353B2C);
  static const Color darkText = Color(0xFFF6F8F2);
  static const Color darkTextSecondary = Color(0xFFA8AE9C);
  static const Color darkTextMuted = Color(0xFF6B7263);

  // ============================================
  //  SEMÁNTICOS
  // ============================================
  static const Color success = Color(0xFF7FA81E);
  static const Color error = Color(0xFFD8503C);
  static const Color warning = Color(0xFFE0A32B);
  static const Color info = Color(0xFF3E7BA8);

  // ============================================
  //  ESPACIADO
  // ============================================
  static const double space2 = 2;
  static const double space4 = 4;
  static const double space6 = 6;
  static const double space8 = 8;
  static const double space12 = 12;
  static const double space16 = 16;
  static const double space20 = 20;
  static const double space24 = 24;
  static const double space32 = 32;
  static const double space40 = 40;
  static const double space48 = 48;

  static const double xs = space8;
  static const double sm = space12;
  static const double md = space16;
  static const double lg = space24;
  static const double xl = space32;
  static const double xxl = space48;

  // ============================================
  //  RADIOS
  // ============================================
  static const double radiusSmall = 8;
  static const double radiusMedium = 12;
  static const double radiusLarge = 16;
  static const double radiusXL = 22;
  static const double radiusFull = 999;

  // ============================================
  //  TIPOGRAFÍA
  // ============================================
  static TextTheme _textTheme(Color primary, Color secondary, Color muted) {
    TextStyle t(double size, FontWeight weight, Color color,
            {double spacing = 0, double height = 1.4}) =>
        GoogleFonts.interTight(
          fontSize: size,
          fontWeight: weight,
          color: color,
          letterSpacing: spacing,
          height: height,
        );

    return TextTheme(
      displayLarge: t(34, FontWeight.w600, primary, spacing: -0.8, height: 1.15),
      displayMedium: t(28, FontWeight.w600, primary, spacing: -0.6, height: 1.2),
      displaySmall: t(24, FontWeight.w600, primary, spacing: -0.4, height: 1.25),
      headlineLarge: t(22, FontWeight.w600, primary, spacing: -0.3),
      headlineMedium: t(19, FontWeight.w600, primary, spacing: -0.2),
      headlineSmall: t(17, FontWeight.w600, primary),
      titleLarge: t(17, FontWeight.w600, primary),
      titleMedium: t(15, FontWeight.w600, primary),
      titleSmall: t(13, FontWeight.w600, primary),
      bodyLarge: t(16, FontWeight.w400, primary, height: 1.55),
      bodyMedium: t(14, FontWeight.w400, secondary, height: 1.55),
      bodySmall: t(12.5, FontWeight.w400, muted, height: 1.5),
      labelLarge: t(13, FontWeight.w600, primary, spacing: 0.1),
      labelMedium: t(11.5, FontWeight.w500, secondary, spacing: 0.3),
      labelSmall: t(10.5, FontWeight.w500, muted, spacing: 0.6),
    );
  }

  // ============================================
  //  TEMA CLARO
  // ============================================
  static ThemeData get lightTheme => _build(
        brightness: Brightness.light,
        bg: lightBg,
        surface: lightSurface,
        surfaceAlt: lightSurfaceAlt,
        border: lightBorder,
        text: lightText,
        textSecondary: lightTextSecondary,
        textMuted: lightTextMuted,
      );

  // ============================================
  //  TEMA OSCURO
  // ============================================
  static ThemeData get darkTheme => _build(
        brightness: Brightness.dark,
        bg: darkBg,
        surface: darkSurface,
        surfaceAlt: darkSurfaceAlt,
        border: darkBorder,
        text: darkText,
        textSecondary: darkTextSecondary,
        textMuted: darkTextMuted,
      );

  static ThemeData _build({
    required Brightness brightness,
    required Color bg,
    required Color surface,
    required Color surfaceAlt,
    required Color border,
    required Color text,
    required Color textSecondary,
    required Color textMuted,
  }) {
    final isLight = brightness == Brightness.light;
    final textTheme = _textTheme(text, textSecondary, textMuted);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: bg,
      canvasColor: bg,
      dividerColor: border,
      colorScheme: ColorScheme(
        brightness: brightness,
        primary: isLight ? ink : lime,
        onPrimary: isLight ? Colors.white : limeDark,
        secondary: lime,
        onSecondary: limeDark,
        tertiary: success,
        onTertiary: Colors.white,
        surface: surface,
        onSurface: text,
        surfaceContainerHighest: surfaceAlt,
        error: error,
        onError: Colors.white,
        outline: border,
        outlineVariant: border,
      ),

      // ---------- APP BAR ----------
      appBarTheme: AppBarTheme(
        backgroundColor: bg,
        surfaceTintColor: Colors.transparent,
        foregroundColor: text,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.headlineMedium,
        iconTheme: IconThemeData(color: text, size: 22),
        systemOverlayStyle: isLight
            ? SystemUiOverlayStyle.dark.copyWith(
                statusBarColor: Colors.transparent,
                systemNavigationBarColor: bg,
                systemNavigationBarIconBrightness: Brightness.dark,
              )
            : SystemUiOverlayStyle.light.copyWith(
                statusBarColor: Colors.transparent,
                systemNavigationBarColor: bg,
                systemNavigationBarIconBrightness: Brightness.light,
              ),
      ),

      // ---------- TARJETAS ----------
      cardTheme: CardThemeData(
        color: surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusLarge),
          side: BorderSide(color: border, width: 1),
        ),
      ),

      // ---------- BOTÓN PRINCIPAL (verde) ----------
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: lime,
          foregroundColor: limeDark,
          disabledBackgroundColor: isLight ? lightBorder : darkBorder,
          disabledForegroundColor: textMuted,
          elevation: 0,
          minimumSize: const Size(0, 52),
          padding: const EdgeInsets.symmetric(horizontal: space24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusFull),
          ),
          textStyle: GoogleFonts.interTight(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),

      // ---------- BOTÓN SECUNDARIO ----------
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: text,
          side: BorderSide(color: border, width: 1.2),
          minimumSize: const Size(0, 52),
          padding: const EdgeInsets.symmetric(horizontal: space24),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(radiusFull),
          ),
          textStyle: GoogleFonts.interTight(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),

      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: isLight ? ink : lime,
          padding: const EdgeInsets.symmetric(
            horizontal: space12,
            vertical: space8,
          ),
          textStyle: GoogleFonts.interTight(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),

      // ---------- CAMPOS ----------
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: space16,
          vertical: space16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: BorderSide(color: border, width: 1),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: BorderSide(color: border, width: 1),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: BorderSide(color: isLight ? ink : lime, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
          borderSide: const BorderSide(color: error, width: 1),
        ),
        hintStyle: textTheme.bodyMedium?.copyWith(color: textMuted),
      ),

      // ---------- NAVEGACIÓN INFERIOR ----------
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: Colors.transparent,
        elevation: 0,
        height: 66,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 23,
            color: states.contains(WidgetState.selected) ? text : textMuted,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => GoogleFonts.interTight(
            fontSize: 11,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w600
                : FontWeight.w500,
            color: states.contains(WidgetState.selected) ? text : textMuted,
          ),
        ),
      ),

      // ---------- OTROS ----------
      chipTheme: ChipThemeData(
        backgroundColor: surfaceAlt,
        selectedColor: lime,
        side: BorderSide(color: border),
        labelStyle: textTheme.labelLarge!,
        secondaryLabelStyle: textTheme.labelLarge!.copyWith(color: limeDark),
        padding: const EdgeInsets.symmetric(horizontal: space12, vertical: space8),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusFull),
        ),
      ),
      dividerTheme: DividerThemeData(color: border, thickness: 1, space: 1),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: isLight ? ink : lime,
        linearTrackColor: border,
        circularTrackColor: border,
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: isLight ? ink : lime,
        inactiveTrackColor: border,
        thumbColor: isLight ? ink : lime,
        overlayColor: lime.withValues(alpha: 0.2),
        trackHeight: 4,
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) =>
            s.contains(WidgetState.selected) ? limeDark : textMuted),
        trackColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.selected) ? lime : border),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusXL),
        ),
        titleTextStyle: textTheme.headlineSmall,
        contentTextStyle: textTheme.bodyMedium,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: ink,
        contentTextStyle: GoogleFonts.interTight(
          fontSize: 14,
          color: Colors.white,
        ),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusMedium),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(radiusXL)),
        ),
      ),
      textTheme: textTheme,
    );
  }
}

/// Atajos de color dependientes del tema.
/// Uso: `context.c.surface` en lugar de constantes fijas.
extension AppColors on BuildContext {
  KaizenColors get c => KaizenColors(Theme.of(this));
}

class KaizenColors {
  final ThemeData _t;
  const KaizenColors(this._t);

  bool get isLight => _t.brightness == Brightness.light;

  Color get bg => _t.scaffoldBackgroundColor;
  Color get surface => _t.colorScheme.surface;
  Color get surfaceAlt => _t.colorScheme.surfaceContainerHighest;
  Color get border => _t.colorScheme.outline;
  Color get text => _t.colorScheme.onSurface;
  Color get textSecondary =>
      isLight ? AppTheme.lightTextSecondary : AppTheme.darkTextSecondary;
  Color get textMuted =>
      isLight ? AppTheme.lightTextMuted : AppTheme.darkTextMuted;

  /// Bloque destacado (la tarjeta oscura del "hoy toca")
  Color get feature => isLight ? AppTheme.ink : AppTheme.darkSurfaceAlt;
  Color get onFeature => Colors.white;
  Color get onFeatureMuted => AppTheme.darkTextSecondary;

  Color get accent => AppTheme.lime;
  Color get onAccent => AppTheme.limeDark;
  Color get accentSoft =>
      isLight ? AppTheme.limeSoft : AppTheme.lime.withValues(alpha: 0.18);
  Color get onAccentSoft => isLight ? AppTheme.limeInk : AppTheme.lime;

  Color get success => AppTheme.success;
  Color get error => AppTheme.error;
  Color get warning => AppTheme.warning;
}
