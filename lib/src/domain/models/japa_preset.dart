class DefaultJapaPreset {
  final String name;
  final Map<String, String> localizedMantras;
  final int beadsPerMala;
  final bool hasPradakshine;

  const DefaultJapaPreset({
    required this.name,
    required this.localizedMantras,
    this.beadsPerMala = 108,
    this.hasPradakshine = false,
  });

  String mantraForLocale(String languageCode) {
    final direct = localizedMantras[languageCode]?.trim();
    if (direct != null && direct.isNotEmpty) return direct;

    for (final code in const ['hi', 'en', 'kn']) {
      final fallback = localizedMantras[code]?.trim();
      if (fallback != null && fallback.isNotEmpty) return fallback;
    }

    return '';
  }
}

const List<DefaultJapaPreset> kDefaultJapaPresets = [
  DefaultJapaPreset(
    name: 'Gayatri Mantra',
    localizedMantras: {
      'en': 'Om Bhur Bhuvah Svah Tat Savitur Varenyam Bhargo Devasya Dhimahi Dhiyo Yo Nah Prachodayat',
      'hi': 'ॐ भूर्भुवः स्वः तत्सवितुर्वरेण्यं भर्गो देवस्य धीमहि धियो यो नः प्रचोदयात्॥',
      'kn': 'ಓಂ ಭೂರ್ಭುವಃ ಸ್ವಃ ತತ್ಸವಿತುರ್ವರೇಣ್ಯಂ ಭರ್ಗೋ ದೇವಸ್ಯ ಧೀಮಹಿ ಧಿಯೋ ಯೋ ನಃ ಪ್ರಚೋದಯಾತ್॥',
    },
    beadsPerMala: 108,
    hasPradakshine: false,
  ),
  DefaultJapaPreset(
    name: 'Ganapathi Mantra',
    localizedMantras: {
      'en': 'Om Gam Ganapataye Namaha',
      'hi': 'ॐ गं गणपतये नमः॥',
      'kn': 'ಓಂ ಗಂ ಗಣಪತಯೇ ನಮಃ॥',
    },
    beadsPerMala: 108,
    hasPradakshine: true,
  ),
  DefaultJapaPreset(
    name: 'Karya Siddhi Mantra',
    localizedMantras: {
      'en': 'Tvam asmin kārya-niryoge pramāṇam hari-sattama | Hanumān yatnam āsthāya duḥkha-kṣayakaro bhava॥',
      'hi': 'त्वमस्मिन् कार्यनिर्योगे प्रमाणं हरिसत्तम। हनुमान् यत्नमास्थाय दुःखक्षयकरो भव॥',
      'kn': 'ತ್ವಮಸ್ಮಿನ್ ಕಾರ್ಯನಿರ್ಯೋಗೇ ಪ್ರಮಾಣಂ ಹರಿಸತ್ತಮ । ಹನುಮಾನ್ ಯತ್ನಮಾಸ್ಥಾಯ ದುಃಖಕ್ಷಯಕರೋ ಭವ॥',
    },
    beadsPerMala: 108,
    hasPradakshine: true,
  ),
  DefaultJapaPreset(
    name: 'Om Namah Shivaya',
    localizedMantras: {
      'en': 'Om Namah Shivaya',
      'hi': 'ॐ नमः शिवाय॥',
      'kn': 'ಓಂ ನಮಃ ಶಿವಾಯ॥',
    },
    beadsPerMala: 108,
    hasPradakshine: true,
  ),

  DefaultJapaPreset(
    name: 'Hare Krishna Maha Mantra',
    localizedMantras: {
      'en': 'Hare Krishna Hare Krishna, Krishna Krishna Hare Hare | Hare Rama Hare Rama, Rama Rama Hare Hare.',
      'hi': 'हरे कृष्ण हरे कृष्ण कृष्ण कृष्ण हरे हरे। हरे राम हरे राम राम राम हरे हरे॥',
      'kn': 'ಹರೆ ಕೃಷ್ಣ ಹರೆ ಕೃಷ್ಣ, ಕೃಷ್ಣ ಕೃಷ್ಣ ಹರೆ ಹರೆ । ಹರೆ ರಾಮ ಹರೆ ರಾಮ, ರಾಮ ರಾಮ ಹರೆ ಹರೆ॥',
    },
    beadsPerMala: 108,
    hasPradakshine: false,
  ),
];
