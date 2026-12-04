import 'package:flutter/material.dart';

/// The app's palette: a neutral black base, gold for actions and progress,
/// and the logo's grape purple only for identity (the level chip and the
/// avatar), never for backgrounds, buttons or progress bars.
class CubaniaColors {
  const CubaniaColors._();

  /// Screen background.
  static const Color ink = Color(0xFF0D0C0F);

  /// Cards, inputs, the bottom bar.
  static const Color surface = Color(0xFF17151B);

  /// Elements on top of a card.
  static const Color surfaceHigh = Color(0xFF211E26);

  /// Borders and dividers.
  static const Color line = Color(0xFF2C2833);

  static const Color text = Color(0xFFF5F1EA);
  static const Color textMuted = Color(0xFFA49EAB);
  static const Color textDim = Color(0xFF6E6875);

  /// The one main action per screen, progress, selection and focus.
  static const Color gold = Color(0xFFF0C75E);
  static const Color onGold = Color(0xFF1C1606);
  static const Color goldSoft = Color(0x21F0C75E);

  /// Selected cards and the song that is playing.
  static const Color goldTint = Color(0xFF1D1912);

  /// Identity only: the level chip and the avatar.
  static const Color uva = Color(0xFF7A3BA8);
  static const Color uvaLight = Color(0xFFD2B0EE);

  /// Correct answers.
  static const Color ok = Color(0xFF5CD28C);
  static const Color okSoft = Color(0x1A5CD28C);
  static const Color onOk = Color(0xFF06210F);

  static const Color error = Color(0xFFF07167);
  static const Color errorSoft = Color(0x1AF07167);
}

/// Font families declared in pubspec.yaml.
class CubaniaFonts {
  const CubaniaFonts._();

  /// Titles and buttons. The font only has capitals.
  static const String display = 'BebasNeue';
  static const String body = 'DMSans';
}

/// Text styles from the design that the Material text theme doesn't cover.
class CubaniaText {
  const CubaniaText._();

  /// A Bebas Neue title, like "¡Hola, Juan!" (50) or "Elige 4 figuras" (34).
  static TextStyle display(double size, {Color color = CubaniaColors.text}) {
    return TextStyle(
      fontFamily: CubaniaFonts.display,
      fontSize: size,
      height: 0.95,
      letterSpacing: size * 0.012,
      color: color,
    );
  }

  /// Small uppercase label over a title, like the date on the home.
  static const TextStyle eyebrow = TextStyle(
    fontFamily: CubaniaFonts.body,
    fontSize: 11,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.9,
    color: CubaniaColors.gold,
  );

  static const TextStyle lead = TextStyle(
    fontFamily: CubaniaFonts.body,
    fontSize: 15.5,
    height: 1.5,
    color: CubaniaColors.textMuted,
  );

  static const TextStyle muted = TextStyle(
    fontFamily: CubaniaFonts.body,
    fontSize: 14,
    height: 1.45,
    color: CubaniaColors.textMuted,
  );

  /// The title of a row inside a card.
  static const TextStyle rowTitle = TextStyle(
    fontFamily: CubaniaFonts.body,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: CubaniaColors.text,
  );

  static const TextStyle rowSubtitle = TextStyle(
    fontFamily: CubaniaFonts.body,
    fontSize: 13.5,
    color: CubaniaColors.textMuted,
  );

  static const TextStyle button = TextStyle(
    fontFamily: CubaniaFonts.display,
    fontSize: 22,
    letterSpacing: 1.5,
  );
}

/// Corner radii: chips inside cards, buttons and inputs, cards, sheets.
class CubaniaRadius {
  const CubaniaRadius._();

  static const BorderRadius chip = BorderRadius.all(Radius.circular(10));
  static const BorderRadius control = BorderRadius.all(Radius.circular(14));
  static const BorderRadius card = BorderRadius.all(Radius.circular(20));
  static const BorderRadius sheet = BorderRadius.vertical(
    top: Radius.circular(28),
  );
}

class AppTheme {
  const AppTheme._();

  static const ColorScheme _scheme = ColorScheme.dark(
    surface: CubaniaColors.ink,
    onSurface: CubaniaColors.text,
    onSurfaceVariant: CubaniaColors.textMuted,
    surfaceContainerLowest: CubaniaColors.ink,
    surfaceContainerLow: CubaniaColors.surface,
    surfaceContainer: CubaniaColors.surface,
    surfaceContainerHigh: CubaniaColors.surfaceHigh,
    surfaceContainerHighest: CubaniaColors.surfaceHigh,
    primary: CubaniaColors.gold,
    onPrimary: CubaniaColors.onGold,
    primaryContainer: CubaniaColors.goldTint,
    onPrimaryContainer: CubaniaColors.gold,
    secondary: CubaniaColors.gold,
    onSecondary: CubaniaColors.onGold,
    tertiary: CubaniaColors.uva,
    onTertiary: CubaniaColors.text,
    error: CubaniaColors.error,
    onError: CubaniaColors.ink,
    errorContainer: CubaniaColors.errorSoft,
    onErrorContainer: CubaniaColors.error,
    outline: CubaniaColors.textDim,
    outlineVariant: CubaniaColors.line,
    surfaceTint: Colors.transparent,
  );

  /// The app only has a dark look, like the web.
  static ThemeData get theme {
    const scheme = _scheme;
    final base = ThemeData(
      colorScheme: scheme,
      useMaterial3: true,
      brightness: Brightness.dark,
      fontFamily: CubaniaFonts.body,
    );
    final textTheme = base.textTheme.apply(
      bodyColor: CubaniaColors.text,
      displayColor: CubaniaColors.text,
    );

    final buttonShape = WidgetStateProperty.all<OutlinedBorder>(
      const RoundedRectangleBorder(borderRadius: CubaniaRadius.control),
    );

    return base.copyWith(
      scaffoldBackgroundColor: CubaniaColors.ink,
      canvasColor: CubaniaColors.ink,
      textTheme: textTheme,
      dividerColor: CubaniaColors.line,
      dividerTheme: const DividerThemeData(
        color: CubaniaColors.line,
        thickness: 1,
        space: 1,
      ),
      appBarTheme: const AppBarTheme(
        centerTitle: true,
        elevation: 0,
        scrolledUnderElevation: 0,
        backgroundColor: CubaniaColors.ink,
        foregroundColor: CubaniaColors.text,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: TextStyle(
          fontFamily: CubaniaFonts.body,
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: CubaniaColors.textMuted,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: CubaniaColors.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 18,
        ),
        hintStyle: const TextStyle(color: CubaniaColors.textDim),
        labelStyle: const TextStyle(color: CubaniaColors.textMuted),
        border: const OutlineInputBorder(borderRadius: CubaniaRadius.control),
        enabledBorder: const OutlineInputBorder(
          borderRadius: CubaniaRadius.control,
          borderSide: BorderSide(color: CubaniaColors.line),
        ),
        disabledBorder: const OutlineInputBorder(
          borderRadius: CubaniaRadius.control,
          borderSide: BorderSide(color: CubaniaColors.line),
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: CubaniaRadius.control,
          borderSide: BorderSide(color: CubaniaColors.gold, width: 1.5),
        ),
        errorBorder: const OutlineInputBorder(
          borderRadius: CubaniaRadius.control,
          borderSide: BorderSide(color: CubaniaColors.error),
        ),
        focusedErrorBorder: const OutlineInputBorder(
          borderRadius: CubaniaRadius.control,
          borderSide: BorderSide(color: CubaniaColors.error, width: 1.5),
        ),
      ),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: CubaniaColors.gold,
        selectionColor: CubaniaColors.goldSoft,
        selectionHandleColor: CubaniaColors.gold,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          minimumSize: WidgetStateProperty.all(const Size.fromHeight(56)),
          shape: buttonShape,
          elevation: WidgetStateProperty.all(0),
          textStyle: WidgetStateProperty.all(CubaniaText.button),
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.disabled)
                ? CubaniaColors.surfaceHigh
                : CubaniaColors.gold,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.disabled)
                ? CubaniaColors.textDim
                : CubaniaColors.onGold,
          ),
          overlayColor: WidgetStateProperty.all(
            CubaniaColors.onGold.withValues(alpha: 0.08),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          minimumSize: WidgetStateProperty.all(const Size.fromHeight(56)),
          shape: buttonShape,
          textStyle: WidgetStateProperty.all(CubaniaText.button),
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.disabled)
                ? CubaniaColors.textDim
                : CubaniaColors.text,
          ),
          side: WidgetStateProperty.all(
            const BorderSide(color: CubaniaColors.line, width: 1.5),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: CubaniaColors.gold,
          textStyle: const TextStyle(
            fontFamily: CubaniaFonts.body,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(foregroundColor: CubaniaColors.text),
      ),
      cardTheme: const CardThemeData(
        elevation: 0,
        margin: EdgeInsets.zero,
        color: CubaniaColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: CubaniaRadius.card,
          side: BorderSide(color: CubaniaColors.line),
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: CubaniaColors.gold,
        linearTrackColor: CubaniaColors.surfaceHigh,
        circularTrackColor: Colors.transparent,
      ),
      sliderTheme: const SliderThemeData(
        trackHeight: 4,
        activeTrackColor: CubaniaColors.gold,
        inactiveTrackColor: CubaniaColors.surfaceHigh,
        thumbColor: CubaniaColors.gold,
        overlayColor: Color(0x2EF0C75E),
        thumbShape: RoundSliderThumbShape(enabledThumbRadius: 7),
        overlayShape: RoundSliderOverlayShape(overlayRadius: 16),
        trackShape: RoundedRectSliderTrackShape(),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 72,
        elevation: 0,
        backgroundColor: CubaniaColors.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: CubaniaColors.goldSoft,
        indicatorShape: const StadiumBorder(),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontFamily: CubaniaFonts.body,
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: states.contains(WidgetState.selected)
                ? CubaniaColors.text
                : CubaniaColors.textDim,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 22,
            color: states.contains(WidgetState.selected)
                ? CubaniaColors.gold
                : CubaniaColors.textDim,
          ),
        ),
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: CubaniaColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: CubaniaRadius.card),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: CubaniaColors.surface,
        surfaceTintColor: Colors.transparent,
        modalBarrierColor: Color(0xB8050406),
        shape: RoundedRectangleBorder(borderRadius: CubaniaRadius.sheet),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: CubaniaColors.surfaceHigh,
        contentTextStyle: TextStyle(
          fontFamily: CubaniaFonts.body,
          color: CubaniaColors.text,
        ),
        shape: RoundedRectangleBorder(borderRadius: CubaniaRadius.control),
      ),
    );
  }
}
