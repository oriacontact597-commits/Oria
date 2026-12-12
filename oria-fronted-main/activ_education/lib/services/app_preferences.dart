import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppPreferences {
  AppPreferences._();
  static final themeMode = ValueNotifier<ThemeMode>(ThemeMode.light);
  static final locale = ValueNotifier<Locale>(const Locale('fr'));

  static Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    themeMode.value = prefs.getBool('oria_dark_mode') == true
        ? ThemeMode.dark
        : ThemeMode.light;
    locale.value = Locale(prefs.getString('oria_locale') ?? 'fr');
  }

  static Future<void> setDarkMode(bool enabled) async {
    themeMode.value = enabled ? ThemeMode.dark : ThemeMode.light;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('oria_dark_mode', enabled);
  }

  static Future<void> setLocale(String languageCode) async {
    locale.value = Locale(languageCode);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('oria_locale', languageCode);
  }
}
