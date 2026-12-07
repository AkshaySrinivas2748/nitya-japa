part of 'count_cubit.dart';

enum CountStatus { initial, loading, ready, saving, error }

class CountState {
  final CountStatus status;
  final DateTime selectedDate;
  final List<JapaType> japaTypes;
  final List<DailyJapaLog> dailyLogs;
  final int? selectedJapaTypeId;
  final int savedJapaCount;
  final int savedPradakshineCount;
  final Map<int, int> unsavedJapaCounts;
  final Map<int, int> unsavedPradakshineCounts;
  final bool showMantra;
  final String? errorMessage;

  const CountState({
    this.status = CountStatus.initial,
    required this.selectedDate,
    this.japaTypes = const [],
    this.dailyLogs = const [],
    this.selectedJapaTypeId,
    this.savedJapaCount = 0,
    this.savedPradakshineCount = 0,
    this.unsavedJapaCounts = const {},
    this.unsavedPradakshineCounts = const {},
    this.showMantra = false,
    this.errorMessage,
  });

  int get sessionJapaCount => selectedJapaTypeId == null
      ? 0
      : (unsavedJapaCounts[selectedJapaTypeId] ?? 0);

  int get sessionPradakshineCount => selectedJapaTypeId == null
      ? 0
      : (unsavedPradakshineCounts[selectedJapaTypeId] ?? 0);

  bool get hasAnyUnsavedCounts =>
      unsavedJapaCounts.values.any((v) => v > 0) ||
      unsavedPradakshineCounts.values.any((v) => v > 0);

  JapaType? get selectedJapaType {
    if (selectedJapaTypeId == null) return null;
    for (final type in japaTypes) {
      if (type.id == selectedJapaTypeId) return type;
    }
    return null;
  }

  String? get activeMantraText {
    final text = selectedJapaType?.mantraText?.trim();
    if (text == null || text.isEmpty) return null;
    return text;
  }

  bool get canShowMantra => activeMantraText != null;

  bool get includePradakshine => selectedJapaType?.hasPradakshine ?? false;

  int get beadsPerMala => selectedJapaType?.beadsPerMala ?? 108;

  int get totalJapaCount => savedJapaCount + sessionJapaCount;

  int get totalPradakshineCount =>
      savedPradakshineCount + sessionPradakshineCount;

  int get completedMalas =>
      beadsPerMala > 0 ? totalJapaCount ~/ beadsPerMala : 0;

  CountState copyWith({
    CountStatus? status,
    DateTime? selectedDate,
    List<JapaType>? japaTypes,
    List<DailyJapaLog>? dailyLogs,
    int? selectedJapaTypeId,
    int? savedJapaCount,
    int? savedPradakshineCount,
    Map<int, int>? unsavedJapaCounts,
    Map<int, int>? unsavedPradakshineCounts,
    bool? showMantra,
    String? errorMessage,
    bool clearError = false,
  }) {
    return CountState(
      status: status ?? this.status,
      selectedDate: selectedDate ?? this.selectedDate,
      japaTypes: japaTypes ?? this.japaTypes,
      dailyLogs: dailyLogs ?? this.dailyLogs,
      selectedJapaTypeId: selectedJapaTypeId ?? this.selectedJapaTypeId,
      savedJapaCount: savedJapaCount ?? this.savedJapaCount,
      savedPradakshineCount:
          savedPradakshineCount ?? this.savedPradakshineCount,
      unsavedJapaCounts: unsavedJapaCounts ?? this.unsavedJapaCounts,
      unsavedPradakshineCounts:
          unsavedPradakshineCounts ?? this.unsavedPradakshineCounts,
      showMantra: showMantra ?? this.showMantra,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}
