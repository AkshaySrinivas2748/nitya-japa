part of 'history_cubit.dart';

enum HistoryRange { all, last7Days, last30Days, custom }

enum HistoryStatus { initial, loading, loaded, error }

class HistoryState extends Equatable {
  final HistoryStatus status;
  final List<JapaType> japaTypes;
  final List<DailyJapaLog> logs;
  final int? selectedTypeId;
  final HistoryRange selectedRange;
  final DateTimeRange? customDateRange;
  final String? errorMessage;

  const HistoryState({
    this.status = HistoryStatus.initial,
    this.japaTypes = const [],
    this.logs = const [],
    this.selectedTypeId,
    this.selectedRange = HistoryRange.all,
    this.customDateRange,
    this.errorMessage,
  });

  Map<int, JapaType> get japaTypeById => {
    for (final type in japaTypes)
      if (type.id != null) type.id!: type,
  };

  int get totalJapa => logs.fold<int>(0, (sum, item) => sum + item.japaCount);

  int get totalMalas => logs.fold<int>(0, (sum, item) => sum + item.malaCount);

  double get computedMalas {
    final typeMap = japaTypeById;
    return logs.fold<double>(0.0, (sum, item) {
      final beads = typeMap[item.japaTypeId]?.beadsPerMala ?? 108;
      return sum + (item.japaCount / (beads > 0 ? beads : 108));
    });
  }

  int get totalPradakshine =>
      logs.fold<int>(0, (sum, item) => sum + (item.pradakshineCount ?? 0));

  HistoryState copyWith({
    HistoryStatus? status,
    List<JapaType>? japaTypes,
    List<DailyJapaLog>? logs,
    int? selectedTypeId,
    bool clearSelectedTypeId = false,
    HistoryRange? selectedRange,
    DateTimeRange? customDateRange,
    bool clearCustomDateRange = false,
    String? errorMessage,
    bool clearError = false,
  }) {
    return HistoryState(
      status: status ?? this.status,
      japaTypes: japaTypes ?? this.japaTypes,
      logs: logs ?? this.logs,
      selectedTypeId: clearSelectedTypeId
          ? null
          : (selectedTypeId ?? this.selectedTypeId),
      selectedRange: selectedRange ?? this.selectedRange,
      customDateRange: clearCustomDateRange
          ? null
          : (customDateRange ?? this.customDateRange),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
    status,
    japaTypes,
    logs,
    selectedTypeId,
    selectedRange,
    customDateRange,
    errorMessage,
  ];
}
