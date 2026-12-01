import 'package:flutter/material.dart';

/// Spacing scale from the blueprint: 4, 8, 12, 16, 24, 32.
class Space {
  static const double xs = 4;
  static const double s = 8;
  static const double m = 12;
  static const double l = 16;
  static const double xl = 24;
  static const double xxl = 32;
}

/// Reminder cards use a large radius (blueprint: about 36 logical px).
const double kCardRadius = 36;

/// Mint tokens, defined once. Rules (blueprint section 6):
///  * accentDecor and secondaryDecor are DECORATION only (fills, switch track):
///    they fail 4.5:1 for small text.
///  * accentStrong (white text on it 5.43:1) and secondaryReadable
///    (5.69:1 on cards) are used for readable content.
@immutable
class MintColors extends ThemeExtension<MintColors> {
  const MintColors({
    required this.pageBackground,
    required this.cardSurface,
    required this.accentDecor,
    required this.accentStrong,
    required this.textPrimary,
    required this.secondaryDecor,
    required this.secondaryReadable,
    required this.warning,
    required this.danger,
  });

  final Color pageBackground;
  final Color cardSurface;
  final Color accentDecor;
  final Color accentStrong;
  final Color textPrimary;
  final Color secondaryDecor;
  final Color secondaryReadable;
  final Color warning;
  final Color danger;

  static const MintColors light = MintColors(
    pageBackground: Color(0xFFEEF5F1),
    cardSurface: Color(0xFFFAFDFB),
    accentDecor: Color(0xFF1F9D78),
    accentStrong: Color(0xFF14785A),
    textPrimary: Color(0xFF17332A),
    secondaryDecor: Color(0xFF7D978D),
    secondaryReadable: Color(0xFF4F6B60),
    warning: Color(0xFF9A3412),
    danger: Color(0xFFB3261E),
  );

  @override
  MintColors copyWith({
    Color? pageBackground,
    Color? cardSurface,
    Color? accentDecor,
    Color? accentStrong,
    Color? textPrimary,
    Color? secondaryDecor,
    Color? secondaryReadable,
    Color? warning,
    Color? danger,
  }) =>
      MintColors(
        pageBackground: pageBackground ?? this.pageBackground,
        cardSurface: cardSurface ?? this.cardSurface,
        accentDecor: accentDecor ?? this.accentDecor,
        accentStrong: accentStrong ?? this.accentStrong,
        textPrimary: textPrimary ?? this.textPrimary,
        secondaryDecor: secondaryDecor ?? this.secondaryDecor,
        secondaryReadable: secondaryReadable ?? this.secondaryReadable,
        warning: warning ?? this.warning,
        danger: danger ?? this.danger,
      );

  @override
  MintColors lerp(ThemeExtension<MintColors>? other, double t) =>
      other is MintColors && t >= 0.5 ? other : this;
}

extension MintContext on BuildContext {
  MintColors get mint => Theme.of(this).extension<MintColors>()!;
}

ThemeData buildMintTheme() {
  const mint = MintColors.light;

  final scheme = ColorScheme.fromSeed(
    seedColor: mint.accentStrong,
    brightness: Brightness.light,
  ).copyWith(
    primary: mint.accentStrong,
    onPrimary: Colors.white,
    surface: mint.cardSurface,
    onSurface: mint.textPrimary,
    onSurfaceVariant: mint.secondaryReadable,
    outline: mint.secondaryReadable,
    outlineVariant: mint.secondaryDecor,
    error: mint.danger,
    onError: Colors.white,
  );

  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: mint.pageBackground,
    extensions: const <ThemeExtension<dynamic>>[mint],
  );

  return base.copyWith(
    textTheme: base.textTheme.apply(
      bodyColor: mint.textPrimary,
      displayColor: mint.textPrimary,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: mint.pageBackground,
      foregroundColor: mint.textPrimary,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
    ),
    cardTheme: CardThemeData(
      color: mint.cardSurface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(kCardRadius),
        side: const BorderSide(color: Color(0x2417332A)),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: mint.cardSurface,
      indicatorColor: mint.accentStrong.withValues(alpha: 0.16),
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? mint.accentStrong
                : mint.secondaryReadable,
          )),
      labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
            fontSize: 12,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
            color: states.contains(WidgetState.selected)
                ? mint.accentStrong
                : mint.secondaryReadable,
          )),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: mint.accentStrong,
      foregroundColor: Colors.white,
    ),
    switchTheme: SwitchThemeData(
      // Visible boundary + decorative accent fill; thumb is white.
      trackColor: WidgetStateProperty.resolveWith((states) =>
          states.contains(WidgetState.selected) ? mint.accentDecor : mint.cardSurface),
      trackOutlineColor: WidgetStateProperty.resolveWith((states) =>
          states.contains(WidgetState.selected) ? mint.accentStrong : mint.secondaryReadable),
      trackOutlineWidth: const WidgetStatePropertyAll<double>(2),
      thumbColor: WidgetStateProperty.resolveWith((states) =>
          states.contains(WidgetState.selected) ? Colors.white : mint.secondaryReadable),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 52),
        backgroundColor: mint.accentStrong,
        foregroundColor: Colors.white,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 52),
        foregroundColor: mint.accentStrong,
        side: BorderSide(color: mint.accentStrong),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        foregroundColor: mint.accentStrong,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: mint.cardSurface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: mint.secondaryReadable),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: mint.secondaryReadable),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: mint.accentStrong, width: 2),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    dividerColor: const Color(0x2417332A),
  );
}
