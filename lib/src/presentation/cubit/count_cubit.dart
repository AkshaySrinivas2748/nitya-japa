import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/data_sources/local/count_db.dart';
import '../../domain/models/daily_japa_log.dart';
import '../../domain/models/japa_preset.dart';
import '../../domain/models/japa_type.dart';

part 'count_state.dart';

class CountCubit extends Cubit<CountState> {
  final CountDb _db;

  CountCubit({required this._db})
    : super(CountState(selectedDate: DateTime.now()));

  Future<void> initialize({DateTime? date, bool clearUnsaved = false}) async {
    final targetDate = date ?? state.selectedDate;
    emit(
      state.copyWith(
        status: CountStatus.loading,
        selectedDate: targetDate,
        clearError: true,
      ),
    );

    try {
      final types = await _db.getJapaTypes();
      int? selectedTypeId = state.selectedJapaTypeId;

      if (types.isNotEmpty) {
        final exists = types.any((t) => t.id == selectedTypeId);
        if (!exists) {
          selectedTypeId = types.first.id;
        }
      } else {
        selectedTypeId = null;
      }

      final logs = await _db.getLogsForDate(targetDate);
      final activeLog = _findLogForType(logs, selectedTypeId);

      emit(
        state.copyWith(
          status: CountStatus.ready,
          japaTypes: types,
          dailyLogs: logs,
          selectedJapaTypeId: selectedTypeId,
          savedJapaCount: activeLog?.japaCount ?? 0,
          savedPradakshineCount: activeLog?.pradakshineCount ?? 0,
          unsavedJapaCounts: clearUnsaved ? const {} : state.unsavedJapaCounts,
          unsavedPradakshineCounts: clearUnsaved
              ? const {}
              : state.unsavedPradakshineCounts,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(status: CountStatus.error, errorMessage: e.toString()),
      );
    }
  }

  Future<void> addJapaType({
    required String name,
    Map<String, String>? localizedMantras,
    String? mantraText,
    int beadsPerMala = 108,
    bool hasPradakshine = false,
  }) async {
    emit(state.copyWith(status: CountStatus.saving, clearError: true));
    try {
      final created = await _db.addJapaType(
        name: name,
        localizedMantras: localizedMantras,
        mantraText: mantraText,
        beadsPerMala: beadsPerMala,
        hasPradakshine: hasPradakshine,
      );

      final types = await _db.getJapaTypes();
      final selectedTypeId = created.id ?? state.selectedJapaTypeId;
      final logs = await _db.getLogsForDate(state.selectedDate);
      final activeLog = _findLogForType(logs, selectedTypeId);

      emit(
        state.copyWith(
          status: CountStatus.ready,
          japaTypes: types,
          dailyLogs: logs,
          selectedJapaTypeId: selectedTypeId,
          savedJapaCount: activeLog?.japaCount ?? 0,
          savedPradakshineCount: activeLog?.pradakshineCount ?? 0,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(status: CountStatus.error, errorMessage: e.toString()),
      );
    }
  }

  Future<void> updateJapaType(JapaType updatedType) async {
    emit(state.copyWith(status: CountStatus.saving, clearError: true));
    try {
      final saved = await _db.updateJapaType(updatedType);
      final types = await _db.getJapaTypes();
      final logs = await _db.getLogsForDate(state.selectedDate);
      final activeId = state.selectedJapaTypeId ?? saved.id;
      final activeLog = _findLogForType(logs, activeId);

      emit(
        state.copyWith(
          status: CountStatus.ready,
          japaTypes: types,
          dailyLogs: logs,
          selectedJapaTypeId: activeId,
          savedJapaCount: activeLog?.japaCount ?? 0,
          savedPradakshineCount: activeLog?.pradakshineCount ?? 0,
          showMantra: false,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(status: CountStatus.error, errorMessage: e.toString()),
      );
    }
  }

  void selectJapaType(int japaTypeId) {
    final activeLog = _findLogForType(state.dailyLogs, japaTypeId);

    emit(
      state.copyWith(
        selectedJapaTypeId: japaTypeId,
        savedJapaCount: activeLog?.japaCount ?? 0,
        savedPradakshineCount: activeLog?.pradakshineCount ?? 0,
        showMantra: false,
        clearError: true,
      ),
    );
  }

  Future<void> changeDate(DateTime date) async {
    await initialize(date: date);
  }

  void toggleShowMantra() {
    if (!state.canShowMantra) return;
    emit(state.copyWith(showMantra: !state.showMantra));
  }

  void increaseJapa() {
    final typeId = state.selectedJapaTypeId;
    if (typeId == null) return;

    final nextMap = Map<int, int>.from(state.unsavedJapaCounts);
    nextMap[typeId] = (nextMap[typeId] ?? 0) + 1;
    emit(state.copyWith(unsavedJapaCounts: nextMap));
  }

  void increasePradakshine() {
    final typeId = state.selectedJapaTypeId;
    if (typeId == null) return;

    final nextMap = Map<int, int>.from(state.unsavedPradakshineCounts);
    nextMap[typeId] = (nextMap[typeId] ?? 0) + 1;
    emit(state.copyWith(unsavedPradakshineCounts: nextMap));
  }

  void resetSessionCounts({bool allTypes = false}) {
    if (allTypes) {
      emit(
        state.copyWith(
          unsavedJapaCounts: const {},
          unsavedPradakshineCounts: const {},
        ),
      );
      return;
    }

    final typeId = state.selectedJapaTypeId;
    if (typeId == null) return;

    final nextJapa = Map<int, int>.from(state.unsavedJapaCounts)
      ..remove(typeId);
    final nextPradakshine = Map<int, int>.from(state.unsavedPradakshineCounts)
      ..remove(typeId);

    emit(
      state.copyWith(
        unsavedJapaCounts: nextJapa,
        unsavedPradakshineCounts: nextPradakshine,
      ),
    );
  }

  Future<void> saveSessionCounts({String? notes}) async {
    final typeId = state.selectedJapaTypeId;
    if (typeId == null) return;

    final hasPradakshine = state.selectedJapaType?.hasPradakshine ?? false;
    final japaDelta = state.sessionJapaCount;
    final pradakshineDelta = hasPradakshine
        ? state.sessionPradakshineCount
        : null;

    if (japaDelta == 0 &&
        (pradakshineDelta == null || pradakshineDelta == 0) &&
        notes == null) {
      return;
    }

    emit(state.copyWith(status: CountStatus.saving, clearError: true));

    try {
      final updatedLog = await _db.addJapaCount(
        japaTypeId: typeId,
        date: state.selectedDate,
        japaDelta: japaDelta,
        pradakshineDelta: pradakshineDelta,
        notes: notes,
      );

      final updatedLogs = _upsertLog(state.dailyLogs, updatedLog);
      final nextJapa = Map<int, int>.from(state.unsavedJapaCounts)
        ..remove(typeId);
      final nextPradakshine = Map<int, int>.from(state.unsavedPradakshineCounts)
        ..remove(typeId);

      emit(
        state.copyWith(
          status: CountStatus.ready,
          dailyLogs: updatedLogs,
          savedJapaCount: updatedLog.japaCount,
          savedPradakshineCount: updatedLog.pradakshineCount ?? 0,
          unsavedJapaCounts: nextJapa,
          unsavedPradakshineCounts: nextPradakshine,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(status: CountStatus.error, errorMessage: e.toString()),
      );
    }
  }

  Future<void> setExactDailyCounts({
    required int japaCount,
    int? pradakshineCount,
    String? notes,
  }) async {
    final typeId = state.selectedJapaTypeId;
    if (typeId == null) return;

    emit(state.copyWith(status: CountStatus.saving, clearError: true));

    try {
      final updatedLog = await _db.setDailyJapaLog(
        japaTypeId: typeId,
        date: state.selectedDate,
        japaCount: japaCount,
        pradakshineCount: pradakshineCount,
        notes: notes,
      );

      final updatedLogs = _upsertLog(state.dailyLogs, updatedLog);
      final nextJapa = Map<int, int>.from(state.unsavedJapaCounts)
        ..remove(typeId);
      final nextPradakshine = Map<int, int>.from(state.unsavedPradakshineCounts)
        ..remove(typeId);

      emit(
        state.copyWith(
          status: CountStatus.ready,
          dailyLogs: updatedLogs,
          savedJapaCount: updatedLog.japaCount,
          savedPradakshineCount: updatedLog.pradakshineCount ?? 0,
          unsavedJapaCounts: nextJapa,
          unsavedPradakshineCounts: nextPradakshine,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(status: CountStatus.error, errorMessage: e.toString()),
      );
    }
  }

  DailyJapaLog? _findLogForType(List<DailyJapaLog> logs, int? typeId) {
    if (typeId == null) return null;
    for (final log in logs) {
      if (log.japaTypeId == typeId) return log;
    }
    return null;
  }

  List<DailyJapaLog> _upsertLog(List<DailyJapaLog> logs, DailyJapaLog updated) {
    final next = List<DailyJapaLog>.from(logs);
    final index = next.indexWhere(
      (item) =>
          item.japaTypeId == updated.japaTypeId &&
          item.logDate == updated.logDate,
    );
    if (index >= 0) {
      next[index] = updated;
    } else {
      next.add(updated);
      next.sort((a, b) => (a.japaName ?? '').compareTo(b.japaName ?? ''));
    }
    return next;
  }

  // Inside CountCubit:

  Future<int> addJapaPresets(
    List<DefaultJapaPreset> presets, {
    String languageCode = 'en',
  }) async {
    emit(state.copyWith(status: CountStatus.saving, clearError: true));
    try {
      final addedCount = await _db.addJapaPresets(
        presets,
        languageCode: languageCode,
      );
      final types = await _db.getJapaTypes();
      int? selectedTypeId = state.selectedJapaTypeId;
      if (selectedTypeId == null && types.isNotEmpty) {
        selectedTypeId = types.first.id;
      }

      final logs = await _db.getLogsForDate(state.selectedDate);
      final activeLog = _findLogForType(logs, selectedTypeId);

      emit(
        state.copyWith(
          status: CountStatus.ready,
          japaTypes: types,
          dailyLogs: logs,
          selectedJapaTypeId: selectedTypeId,
          savedJapaCount: activeLog?.japaCount ?? 0,
          savedPradakshineCount: activeLog?.pradakshineCount ?? 0,
        ),
      );
      return addedCount;
    } catch (e) {
      emit(
        state.copyWith(status: CountStatus.error, errorMessage: e.toString()),
      );
      return 0;
    }
  }
}
