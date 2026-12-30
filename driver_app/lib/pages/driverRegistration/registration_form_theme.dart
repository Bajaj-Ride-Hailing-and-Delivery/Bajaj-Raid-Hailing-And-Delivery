import 'package:flutter/material.dart';

ThemeData registrationFormTheme(BuildContext context) {
  final theme = Theme.of(context);

  return theme.copyWith(
    brightness: Brightness.light,
    colorScheme: theme.colorScheme.copyWith(
      brightness: Brightness.light,
      surface: Colors.white,
      onSurface: Colors.black87,
    ),
    textTheme: theme.textTheme.apply(
      bodyColor: Colors.black87,
      displayColor: Colors.black87,
    ),
    inputDecorationTheme: theme.inputDecorationTheme.copyWith(
      labelStyle: const TextStyle(color: Colors.black54),
      floatingLabelStyle: const TextStyle(color: Colors.black87),
      hintStyle: const TextStyle(color: Colors.black54),
      helperStyle: const TextStyle(color: Colors.black54),
    ),
  );
}
