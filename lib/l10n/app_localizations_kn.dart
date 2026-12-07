// ignore_for_file: deprecated_member_use

// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Kannada (`kn`).
class AppLocalizationsKn extends AppLocalizations {
  AppLocalizationsKn([String locale = 'kn']) : super(locale);

  @override
  String get appTitle => 'ನಿತ್ಯಜಪ';

  @override
  String get homeTab => 'ಮುಖಪುಟ';

  @override
  String get historyTab => 'ಇತಿಹಾಸ';

  @override
  String get settingsTab => 'ಸೆಟ್ಟಿಂಗ್‌ಗಳು';

  @override
  String get saveButton => 'ಉಳಿಸಿ';

  @override
  String get resetButton => 'ಮರುಹೊಂದಿಸಿ';

  @override
  String get japaLabel => 'ಜಪ';

  @override
  String get pradakshineLabel => 'ಪ್ರದಕ್ಷಿಣೆ';

  @override
  String get malasLabel => 'ಮಾಲೆ';

  @override
  String japaCountValue(int count) {
    return 'ಜಪ : $count';
  }
}
