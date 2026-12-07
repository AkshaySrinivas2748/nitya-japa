// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'NityaJapa';

  @override
  String get homeTab => 'Home';

  @override
  String get historyTab => 'History';

  @override
  String get settingsTab => 'Settings';

  @override
  String get saveButton => 'Save';

  @override
  String get resetButton => 'Reset';

  @override
  String get japaLabel => 'Japa';

  @override
  String get pradakshineLabel => 'Pradakshine';

  @override
  String get malasLabel => 'Malas';

  @override
  String japaCountValue(int count) {
    return 'Japa : $count';
  }
}
