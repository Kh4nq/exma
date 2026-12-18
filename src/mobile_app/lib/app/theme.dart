import 'package:flutter/material.dart';

class ExmaColors {
  static const olive = Color(0xFF3E4D1F);
  static const oliveDark = Color(0xFF2D3915);
  static const oliveSoft = Color(0xFF566438);
  static const cream = Color(0xFFF7F7EC);
  static const waveSage = Color(0xFFC8DAA6);
  static const waveMid = Color(0xFFD9E6B7);
  static const waveLime = Color(0xFFEAF1C5);
  static const pastel = Color(0xFFECF2BD);
  static const calloutBg = Color(0xFFEEF3C5);
  static const calloutBorder = Color(0xFFD8E3A3);
  static const pastelInk = Color(0xFF1D2212);
  static const mutedInk = Color(0xFF5C624F);
  static const border = Color(0xFFE2E6D4);
  static const divider = Color(0xFFECEFE1);
  static const mutedBg = Color(0xFFE7EADD);
  static const warmPayBg = Color(0xFFF6F1E6);
  static const warmPayBorder = Color(0xFFE2DAC8);
  static const mintReceiveBg = Color(0xFFEAF3E6);
  static const mintReceiveBorder = Color(0xFFD4E4CE);
  static const dangerInk = Color(0xFF8C2D19);
  static const dangerBg = Color(0xFFFDECEA);
  const ExmaColors._();
}

/// Tabular lining figures so VND columns align cleanly without horizontal jitter.
const List<FontFeature> exmaTabularFigures = [FontFeature.tabularFigures()];

ButtonStyle exmaSecondaryPillStyle() => FilledButton.styleFrom(
      backgroundColor: ExmaColors.pastel,
      foregroundColor: ExmaColors.pastelInk,
      disabledBackgroundColor: ExmaColors.mutedBg,
      disabledForegroundColor: ExmaColors.pastelInk.withValues(alpha: 0.45),
      elevation: 0,
      minimumSize: const Size.fromHeight(52),
      shape: const StadiumBorder(),
      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
    );

class ExmaSecondaryPillButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final Widget child;
  final Widget? icon;

  const ExmaSecondaryPillButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    if (icon != null) {
      return FilledButton.icon(
        style: exmaSecondaryPillStyle(),
        onPressed: onPressed,
        icon: icon!,
        label: child,
      );
    }
    return FilledButton(
      style: exmaSecondaryPillStyle(),
      onPressed: onPressed,
      child: child,
    );
  }
}

/// Borderless input decoration for inputs nested inside white [ExmaFieldCard] containers.
InputDecoration exmaEmbeddedDecoration({
  required String labelText,
  String? hintText,
  String? helperText,
  String? errorText,
  Widget? suffixIcon,
  Widget? prefixIcon,
  bool isDense = false,
}) {
  return InputDecoration(
    labelText: labelText,
    hintText: hintText,
    helperText: helperText,
    errorText: errorText,
    suffixIcon: suffixIcon,
    prefixIcon: prefixIcon,
    isDense: isDense,
    filled: false,
    floatingLabelBehavior: FloatingLabelBehavior.always,
    border: InputBorder.none,
    enabledBorder: InputBorder.none,
    focusedBorder: InputBorder.none,
    errorBorder: InputBorder.none,
    focusedErrorBorder: InputBorder.none,
    disabledBorder: InputBorder.none,
    contentPadding: EdgeInsets.zero,
    labelStyle: const TextStyle(
      fontSize: 13.5,
      fontWeight: FontWeight.w700,
      color: ExmaColors.oliveSoft,
    ),
    floatingLabelStyle: const TextStyle(
      fontSize: 13.5,
      fontWeight: FontWeight.w700,
      color: ExmaColors.olive,
    ),
    hintStyle: TextStyle(
      fontSize: 15,
      fontWeight: FontWeight.w400,
      color: ExmaColors.mutedInk.withValues(alpha: 0.65),
    ),
  );
}

ThemeData exmaTheme() {
  const olive = ExmaColors.olive;
  const cream = ExmaColors.cream;
  const pastel = ExmaColors.pastel;
  const border = ExmaColors.border;
  const fontFallback = ['Be Vietnam Pro', 'Segoe UI', 'Roboto', 'sans-serif'];

  return ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: cream,
    fontFamilyFallback: fontFallback,
    colorScheme: ColorScheme.fromSeed(
      seedColor: olive,
      primary: olive,
      secondaryContainer: pastel,
      surface: cream,
      onSurface: ExmaColors.pastelInk,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: ExmaColors.pastelInk,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
    ),
    textTheme: const TextTheme(
      headlineMedium: TextStyle(
        fontSize: 28,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.4,
        color: ExmaColors.pastelInk,
      ),
      headlineSmall: TextStyle(
        fontSize: 23,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.3,
        color: ExmaColors.pastelInk,
      ),
      titleLarge: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: ExmaColors.pastelInk,
      ),
      titleMedium: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w700,
        color: ExmaColors.pastelInk,
      ),
      bodyLarge: TextStyle(
        fontSize: 15.5,
        height: 1.4,
        color: ExmaColors.pastelInk,
      ),
      bodyMedium: TextStyle(
        fontSize: 14,
        height: 1.4,
        color: ExmaColors.mutedInk,
      ),
      bodySmall: TextStyle(
        fontSize: 12.5,
        height: 1.35,
        color: ExmaColors.mutedInk,
      ),
    ),
    cardTheme: CardThemeData(
      color: Colors.white,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      margin: const EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: border),
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: ExmaColors.divider,
      thickness: 1,
      space: 20,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      floatingLabelBehavior: FloatingLabelBehavior.always,
      labelStyle: const TextStyle(
        fontSize: 13.5,
        fontWeight: FontWeight.w700,
        color: ExmaColors.oliveSoft,
      ),
      floatingLabelStyle: const TextStyle(
        fontSize: 13.5,
        fontWeight: FontWeight.w700,
        color: ExmaColors.olive,
      ),
      hintStyle: TextStyle(
        color: ExmaColors.mutedInk.withValues(alpha: 0.65),
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: olive, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: olive,
        foregroundColor: Colors.white,
        elevation: 0,
        minimumSize: const Size(0, 52),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        backgroundColor: Colors.white,
        foregroundColor: ExmaColors.pastelInk,
        side: const BorderSide(color: Color(0xFFD2DAC0), width: 1.2),
        minimumSize: const Size(0, 48),
        shape: const StadiumBorder(),
        textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: olive,
        textStyle: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        minimumSize: const Size(48, 48),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: Colors.white,
      selectedColor: pastel,
      side: const BorderSide(color: border),
      shape: const StadiumBorder(),
      labelStyle: const TextStyle(
        fontSize: 13.5,
        fontWeight: FontWeight.w600,
        color: ExmaColors.pastelInk,
      ),
    ),
    checkboxTheme: CheckboxThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
      fillColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? olive : null,
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: cream,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: cream,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
    ),
  );
}
