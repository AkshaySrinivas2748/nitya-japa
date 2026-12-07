import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/data_sources/local/count_db.dart';
import '../../domain/models/daily_japa_log.dart';
import '../../domain/models/japa_type.dart';
import 'count_cubit.dart';

part 'history_state.dart';

class HistoryCubit extends Cubit<HistoryState> {
  final CountDb _db;

  HistoryCubit({required this._db}) : super(const HistoryState());

  (DateTime? start, DateTime? end) _resolveDateBounds(
    HistoryRange range,
    DateTimeRange? customRange,
  ) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    switch (range) {
      case HistoryRange.all:
        return (null, null);
      case HistoryRange.last7Days:
        return (today.subtract(const Duration(days: 6)), today);
      case HistoryRange.last30Days:
        return (today.subtract(const Duration(days: 29)), today);
      case HistoryRange.custom:
        if (customRange == null) return (null, null);
        return (customRange.start, customRange.end);
    }
  }

  Future<void> loadHistory() async {
    emit(state.copyWith(status: HistoryStatus.loading, clearError: true));

    try {
      final types = await _db.getJapaTypes(includeInactive: true);
      final (startDate, endDate) = _resolveDateBounds(
        state.selectedRange,
        state.customDateRange,
      );

      final logs = await _db.getLogHistory(
        japaTypeId: state.selectedTypeId,
        startDate: startDate,
        endDate: endDate,
      );

      emit(
        state.copyWith(
          status: HistoryStatus.loaded,
          japaTypes: types,
          logs: logs,
        ),
      );
    } catch (e) {
      emit(
        state.copyWith(status: HistoryStatus.error, errorMessage: e.toString()),
      );
    }
  }

  Future<void> selectJapaType(int? japaTypeId) async {
    emit(
      state.copyWith(
        selectedTypeId: japaTypeId,
        clearSelectedTypeId: japaTypeId == null,
      ),
    );
    await loadHistory();
  }

  Future<void> selectRange(
    HistoryRange range, {
    DateTimeRange? customRange,
  }) async {
    emit(
      state.copyWith(
        selectedRange: range,
        customDateRange: customRange ?? state.customDateRange,
      ),
    );
    await loadHistory();
  }

  Future<void> deleteLog(int logId) async {
    try {
      await _db.deleteDailyLog(logId);
      await loadHistory();
    } catch (e) {
      emit(
        state.copyWith(status: HistoryStatus.error, errorMessage: e.toString()),
      );
    }
  }

  Future<void> addHistoricalLog({
    required int japaTypeId,
    required DateTime date,
    required int japaCount,
    int? pradakshineCount,
    String? notes,
    bool overwriteExisting = false,
    CountCubit? countCubit,
  }) async {
    emit(state.copyWith(status: HistoryStatus.loading, clearError: true));

    try {
      if (overwriteExisting) {
        await _db.setDailyJapaLog(
          japaTypeId: japaTypeId,
          date: date,
          japaCount: japaCount,
          pradakshineCount: pradakshineCount,
          notes: notes,
        );
      } else {
        await _db.addJapaCount(
          japaTypeId: japaTypeId,
          date: date,
          japaDelta: japaCount,
          pradakshineDelta: pradakshineCount,
          notes: notes,
        );
      }

      await loadHistory();

      final now = DateTime.now();
      final isToday =
          date.year == now.year &&
          date.month == now.month &&
          date.day == now.day;
      if (isToday && countCubit != null) {
        await countCubit.initialize(date: countCubit.state.selectedDate);
      }
    } catch (e) {
      emit(
        state.copyWith(status: HistoryStatus.error, errorMessage: e.toString()),
      );
    }
  }

  Future<void> selectType(int? typeId) async {
    emit(
      state.copyWith(
        selectedTypeId: typeId,
        clearSelectedTypeId: typeId == null,
      ),
    );
    await loadHistory();
  }
}
