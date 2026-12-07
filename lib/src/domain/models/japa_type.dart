import 'dart:convert';

class JapaType {
  final int? id;
  final String name;
  final Map<String, String> localizedMantras;
  final int beadsPerMala;
  final bool hasPradakshine;
  final bool isActive;
  final DateTime createdAt;

  const JapaType({
    this.id,
    required this.name,
    this.localizedMantras = const {},
    this.beadsPerMala = 108,
    this.hasPradakshine = false,
    this.isActive = true,
    required this.createdAt,
  });

  /// Returns the mantra for [languageCode], falling back to any available entry.
  String? mantraForLocale(String languageCode) {
    final direct = localizedMantras[languageCode]?.trim();
    if (direct != null && direct.isNotEmpty) return direct;

    for (final code in const ['en', 'hi', 'kn']) {
      final candidate = localizedMantras[code]?.trim();
      if (candidate != null && candidate.isNotEmpty) return candidate;
    }

    for (final value in localizedMantras.values) {
      final trimmed = value.trim();
      if (trimmed.isNotEmpty) return trimmed;
    }

    return null;
  }

  String? get mantraText => mantraForLocale('en');

  static Map<String, String> _decodeMantras(dynamic raw) {
    if (raw == null) return const {};
    final str = raw.toString().trim();
    if (str.isEmpty) return const {};

    if (str.startsWith('{')) {
      try {
        final decoded = jsonDecode(str);
        if (decoded is Map) {
          final result = <String, String>{};
          decoded.forEach((k, v) {
            final key = k.toString().trim();
            final val = v?.toString().trim() ?? '';
            if (key.isNotEmpty && val.isNotEmpty) {
              result[key] = val;
            }
          });
          return result;
        }
      } catch (_) {
        // Treat plain text as default English entry if not valid JSON.
      }
    }

    return {'en': str};
  }

  static String? _encodeMantras(Map<String, String> mantras) {
    final cleaned = <String, String>{};
    mantras.forEach((k, v) {
      final key = k.trim();
      final val = v.trim();
      if (key.isNotEmpty && val.isNotEmpty) {
        cleaned[key] = val;
      }
    });
    if (cleaned.isEmpty) return null;
    return jsonEncode(cleaned);
  }

  factory JapaType.fromMap(Map<String, dynamic> map) {
    return JapaType(
      id: map['id'] as int?,
      name: map['name'] as String,
      localizedMantras: _decodeMantras(map['mantra_text']),
      beadsPerMala: (map['beads_per_mala'] as int?) ?? 108,
      hasPradakshine: (map['has_pradakshine'] as int?) == 1,
      isActive: (map['is_active'] as int?) == 1,
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'name': name.trim(),
      'mantra_text': _encodeMantras(localizedMantras),
      'beads_per_mala': beadsPerMala,
      'has_pradakshine': hasPradakshine ? 1 : 0,
      'is_active': isActive ? 1 : 0,
      'created_at': createdAt.toIso8601String(),
    };
  }

  JapaType copyWith({
    int? id,
    String? name,
    Map<String, String>? localizedMantras,
    int? beadsPerMala,
    bool? hasPradakshine,
    bool? isActive,
    DateTime? createdAt,
  }) {
    return JapaType(
      id: id ?? this.id,
      name: name ?? this.name,
      localizedMantras: localizedMantras ?? this.localizedMantras,
      beadsPerMala: beadsPerMala ?? this.beadsPerMala,
      hasPradakshine: hasPradakshine ?? this.hasPradakshine,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
