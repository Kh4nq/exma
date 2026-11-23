import 'package:flutter/material.dart';

ThemeData exmaTheme() {
  const olive = Color(0xFF4A582C),
      cream = Color(0xFFFAF9F0),
      pastel = Color(0xFFECF2C4),
      border = Color(0xFFE2E5D8);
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
