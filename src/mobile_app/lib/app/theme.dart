import 'package:flutter/material.dart';

class ExmaColors {
  static const olive = Color(0xFF4A582C);
  static const cream = Color(0xFFFAF9F0);
  static const pastel = Color(0xFFECF2C4);
  static const pastelInk = Color(0xFF232A16);
  static const border = Color(0xFFE2E5D8);
  static const mutedBg = Color(0xFFEBECE2);
  static const dangerInk = Color(0xFF8C2D19);
  const ExmaColors._();
}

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

ThemeData exmaTheme() {
  const olive = ExmaColors.olive,
      cream = ExmaColors.cream,
      pastel = ExmaColors.pastel,
      border = ExmaColors.border;
  return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: cream,
      colorScheme: ColorScheme.fromSeed(
          seedColor: olive,
          primary: olive,
          secondaryContainer: pastel,
          surface: cream),
      appBarTheme: const AppBarTheme(
          backgroundColor: cream, foregroundColor: olive, centerTitle: false),
      textTheme: const TextTheme(
          headlineSmall: TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
          titleLarge: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
          bodyLarge: TextStyle(fontSize: 16, height: 1.45)),
      cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          margin: const EdgeInsets.symmetric(vertical: 7),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: const BorderSide(color: border))),
      inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: border)),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: border)),
          contentPadding: const EdgeInsets.all(16)),
      filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
              backgroundColor: olive,
              foregroundColor: Colors.white,
              minimumSize: const Size(0, 52),
              shape: const StadiumBorder())),
      outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
              minimumSize: const Size(0, 48), shape: const StadiumBorder())));
}
