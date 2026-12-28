import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LanguageSettings {
  static final ValueNotifier<Locale?> locale = ValueNotifier(null);

  static Future<void> load() async {
    final preferences = await SharedPreferences.getInstance();
    final languageCode = preferences.getString('app_language');
    if (languageCode == 'en' || languageCode == 'am') {
      locale.value = Locale(languageCode!);
    }
  }

  static Locale get selectedLocale {
    final savedLocale = locale.value;
    if (savedLocale != null) return savedLocale;

    for (final deviceLocale
        in WidgetsBinding.instance.platformDispatcher.locales) {
      if (deviceLocale.languageCode == 'am' ||
          deviceLocale.languageCode == 'en') {
        return Locale(deviceLocale.languageCode);
      }
    }
    return const Locale('en');
  }

  static Future<void> setLocale(Locale value) async {
    if (value.languageCode != 'en' && value.languageCode != 'am') {
      throw ArgumentError.value(value, 'value', 'Unsupported app language.');
    }
    final preferences = await SharedPreferences.getInstance();
    final saved = await preferences.setString(
      'app_language',
      value.languageCode,
    );
    if (!saved) {
      throw Exception('Could not save the selected language.');
    }
    locale.value = value;
  }

  static Future<void> select(BuildContext context, Locale value) async {
    await setLocale(value);
    if (context.mounted) Navigator.of(context).pop();
  }

  static Future<void> showPicker(BuildContext context) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Language / ቋንቋ'),
        content: ValueListenableBuilder<Locale?>(
          valueListenable: locale,
          builder: (context, value, _) {
            final currentLocale = value ?? selectedLocale;
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  title: const Text('English'),
                  trailing: currentLocale.languageCode == 'en'
                      ? const Icon(Icons.check)
                      : null,
                  onTap: () => unawaited(
                    _selectFromDialog(dialogContext, const Locale('en')),
                  ),
                ),
                ListTile(
                  title: const Text('አማርኛ'),
                  trailing: currentLocale.languageCode == 'am'
                      ? const Icon(Icons.check)
                      : null,
                  onTap: () => unawaited(
                    _selectFromDialog(dialogContext, const Locale('am')),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  static Future<void> _selectFromDialog(
    BuildContext context,
    Locale value,
  ) async {
    try {
      await select(context, value);
    } on Exception catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString())),
      );
    }
  }
}
