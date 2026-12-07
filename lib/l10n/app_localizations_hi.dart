// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class AppLocalizationsHi extends AppLocalizations {
  AppLocalizationsHi([String locale = 'hi']) : super(locale);

  @override
  String get appTitle => 'नित्यजप';

  @override
  String get homeTab => 'होम';

  @override
  String get historyTab => 'इतिहास';

  @override
  String get settingsTab => 'सेटिंग्स';

  @override
  String get saveButton => 'सहेजें';

  @override
  String get resetButton => 'रीसेट';

  @override
  String get japaLabel => 'जप';

  @override
  String get pradakshineLabel => 'प्रदक्षिणा';

  @override
  String get malasLabel => 'माला';

  @override
  String japaCountValue(int count) {
    return 'जप : $count';
  }
}
