import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/data_sources/local/count_db.dart';
import '../../domain/models/japa_type.dart';
import '../cubit/count_cubit.dart';
import '../cubit/history_cubit.dart';
import 'history_screen.dart';
import 'home_screen.dart';
import 'settings_screen.dart';

class MainShellScreen extends StatefulWidget {
  const MainShellScreen({super.key});

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  int _currentIndex = 0;

  Future<void> _openAddOldLogDialog(BuildContext context) async {
    final countCubit = context.read<CountCubit>();
    final historyCubit = context.read<HistoryCubit>();
    final db = context.read<CountDb>();

    final types = countCubit.state.japaTypes.isNotEmpty
        ? countCubit.state.japaTypes
        : await db.getJapaTypes(includeInactive: true);

    if (!context.mounted) return;

    if (types.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Add a Japa type first.')));
      return;
    }

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return _AddOldLogDialog(
          japaTypes: types,
          initialJapaTypeId:
              countCubit.state.selectedJapaTypeId ?? types.first.id!,
          onSubmit:
              ({
                required int japaTypeId,
                required DateTime date,
                required int japaCount,
                int? pradakshineCount,
                String? notes,
                required bool overwriteExisting,
              }) async {
                await historyCubit.addHistoricalLog(
                  japaTypeId: japaTypeId,
                  date: date,
                  japaCount: japaCount,
                  pradakshineCount: pradakshineCount,
                  notes: notes,
                  overwriteExisting: overwriteExisting,
                  countCubit: countCubit,
                );
              },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider<HistoryCubit>(
      create: (context) =>
          HistoryCubit(db: context.read<CountDb>())..loadHistory(),
      child: Builder(
        builder: (shellContext) {
          return Scaffold(
            body: IndexedStack(
              index: _currentIndex,
              children: const [HomeScreen(), HistoryScreen(), SettingsScreen()],
            ),
            floatingActionButton: _currentIndex == 1
                ? FloatingActionButton.extended(
                    onPressed: () => _openAddOldLogDialog(shellContext),
                    icon: const Icon(Icons.history_edu),
                    label: const Text('Add Old Log'),
                  )
                : null,
            bottomNavigationBar: NavigationBar(
              selectedIndex: _currentIndex,
              onDestinationSelected: (index) async {
                setState(() => _currentIndex = index);
                if (index == 1) {
                  await shellContext.read<HistoryCubit>().loadHistory();
                }
              },
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home),
                  label: 'Home',
                ),
                NavigationDestination(
                  icon: Icon(Icons.history_outlined),
                  selectedIcon: Icon(Icons.history),
                  label: 'History',
                ),
                NavigationDestination(
                  icon: Icon(Icons.settings_outlined),
                  selectedIcon: Icon(Icons.settings),
                  label: 'Settings',
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _AddOldLogDialog extends StatefulWidget {
  final List<JapaType> japaTypes;
  final int initialJapaTypeId;
  final Future<void> Function({
    required int japaTypeId,
    required DateTime date,
    required int japaCount,
    int? pradakshineCount,
    String? notes,
    required bool overwriteExisting,
  })
  onSubmit;

  const _AddOldLogDialog({
    required this.japaTypes,
    required this.initialJapaTypeId,
    required this.onSubmit,
  });

  @override
  State<_AddOldLogDialog> createState() => _AddOldLogDialogState();
}

class _AddOldLogDialogState extends State<_AddOldLogDialog> {
  late int _selectedTypeId;
  late DateTime _selectedDate;
  late final TextEditingController _japaController;
  late final TextEditingController _pradakshineController;
  late final TextEditingController _notesController;
  bool _overwriteExisting = false;

  @override
  void initState() {
    super.initState();
    _selectedTypeId = widget.initialJapaTypeId;
    final now = DateTime.now();
    _selectedDate = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(const Duration(days: 1));
    _japaController = TextEditingController(text: '108');
    _pradakshineController = TextEditingController(text: '0');
    _notesController = TextEditingController();
  }

  @override
  void dispose() {
    _japaController.dispose();
    _pradakshineController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  JapaType? get _currentType {
    for (final t in widget.japaTypes) {
      if (t.id == _selectedTypeId) return t;
    }
    return null;
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020, 1, 1),
      lastDate: DateTime(now.year, now.month, now.day),
    );
    if (picked == null || !mounted) return;
    setState(() => _selectedDate = picked);
  }

  Future<void> _save() async {
    final japaCount = int.tryParse(_japaController.text.trim()) ?? 0;
    if (japaCount < 0) return;

    final includePradakshine = _currentType?.hasPradakshine ?? false;
    final pradakshineValue = includePradakshine
        ? (int.tryParse(_pradakshineController.text.trim()) ?? 0)
        : null;
    final notes = _notesController.text.trim();
    final overwrite = _overwriteExisting;
    final selectedDate = _selectedDate;
    final typeId = _selectedTypeId;

    Navigator.of(context).pop();

    await widget.onSubmit(
      japaTypeId: typeId,
      date: selectedDate,
      japaCount: japaCount,
      pradakshineCount: pradakshineValue,
      notes: notes.isEmpty ? null : notes,
      overwriteExisting: overwrite,
    );
  }

  @override
  Widget build(BuildContext context) {
    final includePradakshine = _currentType?.hasPradakshine ?? false;

    return AlertDialog(
      title: const Text('Add Old Japa Log'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<int>(
              key: ValueKey(_selectedTypeId),
              initialValue: _selectedTypeId,
              decoration: const InputDecoration(
                labelText: 'Japa Type',
                border: OutlineInputBorder(),
              ),
              items: widget.japaTypes
                  .where((t) => t.id != null)
                  .map(
                    (t) =>
                        DropdownMenuItem<int>(value: t.id, child: Text(t.name)),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() => _selectedTypeId = value);
                }
              },
            ),
            const SizedBox(height: 12),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Log Date'),
              subtitle: Text(CountDb.formatLogDate(_selectedDate)),
              trailing: const Icon(Icons.calendar_today),
              onTap: _pickDate,
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _japaController,
              decoration: const InputDecoration(
                labelText: 'Japa Count',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
            ),
            if (includePradakshine) ...[
              const SizedBox(height: 12),
              TextField(
                controller: _pradakshineController,
                decoration: const InputDecoration(
                  labelText: 'Pradakshine Count',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
              ),
            ],
            const SizedBox(height: 12),
            TextField(
              controller: _notesController,
              decoration: const InputDecoration(
                labelText: 'Notes (Optional)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Set exact total instead of adding'),
              value: _overwriteExisting,
              onChanged: (value) => setState(() => _overwriteExisting = value),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(onPressed: _save, child: const Text('Save Log')),
      ],
    );
  }
}
