class DailyJapaLog {
  final int? id;
  final int japaTypeId;
  final String logDate;
  final int japaCount;
  final int malaCount;
  final int? pradakshineCount;
  final String? notes;
  final DateTime updatedAt;

  final String? japaName;
  final String? mantraText;
  final int? beadsPerMala;
  final bool? hasPradakshine;

  const DailyJapaLog({
    this.id,
    required this.japaTypeId,
    required this.logDate,
    this.japaCount = 0,
    this.malaCount = 0,
    this.pradakshineCount,
    this.notes,
    required this.updatedAt,
    this.japaName,
    this.mantraText,
    this.beadsPerMala,
    this.hasPradakshine,
  });

  factory DailyJapaLog.fromMap(Map<String, dynamic> map) {
    return DailyJapaLog(
      id: map['id'] as int?,
      japaTypeId: map['japa_type_id'] as int,
      logDate: map['log_date'] as String,
      japaCount: (map['japa_count'] as int?) ?? 0,
      malaCount: (map['mala_count'] as int?) ?? 0,
      pradakshineCount: map['pradakshine_count'] as int?,
      notes: map['notes'] as String?,
      updatedAt: DateTime.parse(map['updated_at'] as String),
      japaName: map['japa_name'] as String?,
      mantraText: map['mantra_text'] as String?,
      beadsPerMala: map['beads_per_mala'] as int?,
      hasPradakshine: map.containsKey('has_pradakshine')
          ? (map['has_pradakshine'] as int?) == 1
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'japa_type_id': japaTypeId,
      'log_date': logDate,
      'japa_count': japaCount,
      'mala_count': malaCount,
      'pradakshine_count': pradakshineCount,
      'notes': notes,
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  DailyJapaLog copyWith({
    int? id,
    int? japaTypeId,
    String? logDate,
    int? japaCount,
    int? malaCount,
    int? pradakshineCount,
    String? notes,
    DateTime? updatedAt,
    String? japaName,
    String? mantraText,
    int? beadsPerMala,
    bool? hasPradakshine,
  }) {
    return DailyJapaLog(
      id: id ?? this.id,
      japaTypeId: japaTypeId ?? this.japaTypeId,
      logDate: logDate ?? this.logDate,
      japaCount: japaCount ?? this.japaCount,
      malaCount: malaCount ?? this.malaCount,
      pradakshineCount: pradakshineCount ?? this.pradakshineCount,
      notes: notes ?? this.notes,
      updatedAt: updatedAt ?? this.updatedAt,
      japaName: japaName ?? this.japaName,
      mantraText: mantraText ?? this.mantraText,
      beadsPerMala: beadsPerMala ?? this.beadsPerMala,
      hasPradakshine: hasPradakshine ?? this.hasPradakshine,
    );
  }
}
