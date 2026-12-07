import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/data_sources/local/count_db.dart';
import '../../domain/models/daily_japa_log.dart';
import '../cubit/count_cubit.dart';
import '../cubit/history_cubit.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<HistoryCubit>(
      create: (context) =>
          HistoryCubit(db: context.read<CountDb>())..loadHistory(),
      child: const _DetailsView(),
    );
  }
}

class _DetailsView extends StatelessWidget {
  const _DetailsView();

  String _rangeLabel(HistoryRange range, DateTimeRange? customRange) {
    switch (range) {
      case HistoryRange.all:
        return 'All Dates';
      case HistoryRange.last7Days:
        return 'Last 7 Days';
      case HistoryRange.last30Days:
        return 'Last 30 Days';
      case HistoryRange.custom:
        if (customRange == null) return 'Custom';
        final start = CountDb.formatLogDate(customRange.start);
        final end = CountDb.formatLogDate(customRange.end);
        return '$start to $end';
    }
  }

  Future<void> _pickCustomRange(
    BuildContext context,
    HistoryState state,
  ) async {
    final cubit = context.read<HistoryCubit>();
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020, 1, 1),
      lastDate: DateTime(now.year + 1, 12, 31),
      initialDateRange:
          state.customDateRange ??
          DateTimeRange(start: now.subtract(const Duration(days: 6)), end: now),
    );
    if (picked == null || !context.mounted) return;
    await cubit.selectRange(HistoryRange.custom, customRange: picked);
  }

  Future<void> _onRangeChipSelected(
    BuildContext context,
    HistoryState state,
    HistoryRange range,
  ) async {
    if (range == HistoryRange.custom) {
      await _pickCustomRange(context, state);
      return;
    }
    await context.read<HistoryCubit>().selectRange(range);
  }

  Future<void> _onDeleteLog(BuildContext context, DailyJapaLog log) async {
    if (log.id == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Log'),
        content: Text(
          'Delete ${log.japaName ?? 'Japa #${log.japaTypeId}'} entry for ${log.logDate}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    final historyCubit = context.read<HistoryCubit>();
    final countCubit = context.read<CountCubit>();

    await historyCubit.deleteLog(log.id!);
    if (!context.mounted) return;
    await countCubit.initialize();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('Japa History'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
            onPressed: () => context.read<HistoryCubit>().loadHistory(),
          ),
        ],
      ),
      body: BlocBuilder<HistoryCubit, HistoryState>(
        builder: (context, state) {
          return Column(
            children: [
              _FiltersBar(
                state: state,
                rangeLabel: _rangeLabel(
                  state.selectedRange,
                  state.customDateRange,
                ),
                onRangeSelected: (range) =>
                    _onRangeChipSelected(context, state, range),
                onCustomTap: () => _pickCustomRange(context, state),
              ),
              _SummaryCard(
                totalJapa: state.totalJapa,
                totalMalas: state.totalMalas,
                totalPradakshine: state.totalPradakshine,
              ),
              Expanded(
                child: _HistoryList(
                  state: state,
                  onDelete: (log) => _onDeleteLog(context, log),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _FiltersBar extends StatelessWidget {
  final HistoryState state;
  final String rangeLabel;
  final ValueChanged<HistoryRange> onRangeSelected;
  final VoidCallback onCustomTap;

  const _FiltersBar({
    required this.state,
    required this.rangeLabel,
    required this.onRangeSelected,
    required this.onCustomTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: const Text('All Japas'),
                    selected: state.selectedTypeId == null,
                    onSelected: (_) =>
                        context.read<HistoryCubit>().selectType(null),
                  ),
                ),
                ...state.japaTypes.map((type) {
                  final isSelected = state.selectedTypeId == type.id;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(type.name),
                      selected: isSelected,
                      onSelected: (_) {
                        context.read<HistoryCubit>().selectType(
                          isSelected ? null : type.id,
                        );
                      },
                    ),
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: HistoryRange.values.map((range) {
                final isSelected = state.selectedRange == range;
                final label = range == HistoryRange.custom
                    ? rangeLabel
                    : _presetLabel(range);
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(label),
                    selected: isSelected,
                    onSelected: (_) {
                      if (range == HistoryRange.custom && isSelected) {
                        onCustomTap();
                      } else {
                        onRangeSelected(range);
                      }
                    },
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  String _presetLabel(HistoryRange range) {
    switch (range) {
      case HistoryRange.all:
        return 'All Dates';
      case HistoryRange.last7Days:
        return 'Last 7 Days';
      case HistoryRange.last30Days:
        return 'Last 30 Days';
      case HistoryRange.custom:
        return 'Custom';
    }
  }
}

class _SummaryCard extends StatelessWidget {
  final int totalJapa;
  final int totalMalas;
  final int totalPradakshine;

  const _SummaryCard({
    required this.totalJapa,
    required this.totalMalas,
    required this.totalPradakshine,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _SummaryStat(label: 'Total Japa', value: '$totalJapa'),
            _SummaryStat(label: 'Malas', value: '$totalMalas'),
            _SummaryStat(label: 'Pradakshine', value: '$totalPradakshine'),
          ],
        ),
      ),
    );
  }
}

class _SummaryStat extends StatelessWidget {
  final String label;
  final String value;

  const _SummaryStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(value, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 2),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class _HistoryList extends StatelessWidget {
  final HistoryState state;
  final ValueChanged<DailyJapaLog> onDelete;

  const _HistoryList({required this.state, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    if (state.status == HistoryStatus.loading && state.logs.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (state.status == HistoryStatus.error && state.errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text('Failed to load history: ${state.errorMessage}'),
        ),
      );
    }

    if (state.logs.isEmpty) {
      return const Center(
        child: Text('No Japa logs found for the selected filter.'),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: state.logs.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final log = state.logs[index];
        final showPradakshine =
            (log.hasPradakshine ?? false) || ((log.pradakshineCount ?? 0) > 0);

        return Card(
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 8,
            ),
            title: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    log.japaName ?? 'Japa #${log.japaTypeId}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
                Text(
                  log.logDate,
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
              ],
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Japa: ${log.japaCount}  •  Malas: ${log.malaCount}'
                    '${showPradakshine ? '  •  Pradakshine: ${log.pradakshineCount ?? 0}' : ''}',
                  ),
                  if (log.notes != null && log.notes!.trim().isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      log.notes!,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
            trailing: log.id == null
                ? null
                : IconButton(
                    icon: const Icon(Icons.delete_outline),
                    tooltip: 'Delete entry',
                    onPressed: () => onDelete(log),
                  ),
          ),
        );
      },
    );
  }
}
