import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeCubit extends Cubit<ThemeMode> {
  static const String _themeModeKey = 'theme_mode';
  final SharedPreferences? _prefs;

  ThemeCubit({SharedPreferences? prefs})
    : _prefs = prefs,
      super(_readInitialThemeMode(prefs));

  static ThemeMode _readInitialThemeMode(SharedPreferences? prefs) {
    final saved = prefs?.getString(_themeModeKey);
    switch (saved) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    emit(mode);
    await _prefs?.setString(_themeModeKey, mode.name);
  }
}
