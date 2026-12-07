import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LocaleCubit extends Cubit<Locale> {
  static const String _localeKey = 'app_locale';
  final SharedPreferences? _prefs;

  LocaleCubit({SharedPreferences? prefs})
    : _prefs = prefs,
      super(_readInitialLocale(prefs));

  static Locale _readInitialLocale(SharedPreferences? prefs) {
    final code = prefs?.getString(_localeKey);
    switch (code) {
      case 'hi':
        return const Locale('hi');
      case 'kn':
        return const Locale('kn');
      default:
        return const Locale('en');
    }
  }

  Future<void> setLocale(Locale locale) async {
    emit(locale);
    await _prefs?.setString(_localeKey, locale.languageCode);
  }
}
