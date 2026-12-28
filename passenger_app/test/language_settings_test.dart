import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:passenger_app/services/language_settings.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    LanguageSettings.locale.value = null;
  });

  test('selected language is persisted and restored on startup', () async {
    await LanguageSettings.setLocale(const Locale('am'));
    expect(LanguageSettings.locale.value, const Locale('am'));

    LanguageSettings.locale.value = null;
    await LanguageSettings.load();

    expect(LanguageSettings.locale.value, const Locale('am'));
  });
}
