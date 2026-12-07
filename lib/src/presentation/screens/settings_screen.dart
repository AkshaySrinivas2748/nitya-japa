import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:file_picker/file_picker.dart';

import '../../data/data_sources/local/count_db.dart';
import '../../domain/models/japa_preset.dart';
import '../../domain/models/japa_type.dart';
import '../cubit/count_cubit.dart';
import '../cubit/history_cubit.dart';
import '../cubit/locale_cubit.dart';
import '../cubit/theme_cubit.dart';
import '../widgets/mantra_inputs.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _showEditJapaDialog(
    BuildContext context,
    JapaType japaType,
  ) async {
    final countCubit = context.read<CountCubit>();
    final historyCubit = context.read<HistoryCubit>();

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return _EditJapaTypeDialog(
          japaType: japaType,
          onSave: (updated) async {
            await countCubit.updateJapaType(updated);
            await historyCubit.loadHistory();
          },
        );
      },
    );
  }

  Future<void> _onRestoreDatabase(BuildContext context) async {
    final db = context.read<CountDb>();
    final countCubit = context.read<CountCubit>();
    final historyCubit = context.read<HistoryCubit>();
    final messenger = ScaffoldMessenger.of(context);

    final PlatformFile? pickedFile = await FilePicker.pickFile(
      type: FileType.any,
    );
    if (pickedFile == null) return;

    final pickedPath = pickedFile.path;
    if (pickedPath == null || !context.mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Restore Database?'),
        content: const Text(
          'This will replace your current Japa types and daily logs with the selected backup file.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Restore'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    try {
      await db.restoreDatabaseFromFile(pickedPath);
      if (!context.mounted) return;
      await Future.wait([countCubit.initialize(), historyCubit.loadHistory()]);
      if (!context.mounted) return;
      messenger.showSnackBar(
        const SnackBar(content: Text('Database restored successfully.')),
      );
    } catch (e) {
      if (!context.mounted) return;
      messenger.showSnackBar(SnackBar(content: Text('Restore failed: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final languageCode = context.watch<LocaleCubit>().state.languageCode;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('Settings'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const SizedBox(height: 24),
          Text(
            'Backup & Restore',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: const Icon(Icons.restore),
              title: const Text('Restore Database'),
              subtitle: const Text(
                'Import a previously exported .db backup file',
              ),
              onTap: () => _onRestoreDatabase(context),
            ),
          ),
          BlocBuilder<LocaleCubit, Locale>(
            builder: (context, locale) {
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: SegmentedButton<String>(
                    segments: const [
                      ButtonSegment<String>(
                        value: 'en',
                        label: Text('English'),
                      ),
                      ButtonSegment<String>(value: 'hi', label: Text('हिन्दी')),
                      ButtonSegment<String>(value: 'kn', label: Text('ಕನ್ನಡ')),
                    ],
                    selected: <String>{locale.languageCode},
                    onSelectionChanged: (selection) {
                      context.read<LocaleCubit>().setLocale(
                        Locale(selection.first),
                      );
                    },
                  ),
                ),
              );
            },
          ),
          BlocBuilder<CountCubit, CountState>(
            builder: (context, state) {
              final existingNames = state.japaTypes
                  .map((t) => t.name.trim().toLowerCase())
                  .toSet();

              final remainingPresets = kDefaultJapaPresets
                  .where(
                    (p) => !existingNames.contains(p.name.trim().toLowerCase()),
                  )
                  .toList();

              if (remainingPresets.isEmpty) {
                return const SizedBox.shrink();
              }

              final isSaving = state.status == CountStatus.saving;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Suggested Default Japas',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      if (remainingPresets.length > 1)
                        TextButton.icon(
                          onPressed: isSaving
                              ? null
                              : () async {
                                  final cubit = context.read<CountCubit>();
                                  final messenger = ScaffoldMessenger.of(
                                    context,
                                  );
                                  final count = await cubit.addJapaPresets(
                                    remainingPresets,
                                    languageCode: languageCode,
                                  );
                                  if (!context.mounted) return;
                                  messenger.showSnackBar(
                                    SnackBar(
                                      content: Text('Added $count Japas'),
                                    ),
                                  );
                                },
                          icon: const Icon(Icons.playlist_add),
                          label: const Text('Add All'),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ...remainingPresets.map((preset) {
                    final displayMantra = preset.mantraForLocale(languageCode);

                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        title: Text(preset.name),
                        subtitle: Text(
                          '$displayMantra\n${preset.beadsPerMala} beads/mala • Pradakshine: ${preset.hasPradakshine ? 'Yes' : 'No'}',
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                        isThreeLine: true,
                        trailing: OutlinedButton.icon(
                          onPressed: isSaving
                              ? null
                              : () async {
                                  final cubit = context.read<CountCubit>();
                                  final messenger = ScaffoldMessenger.of(
                                    context,
                                  );
                                  await cubit.addJapaPresets([
                                    preset,
                                  ], languageCode: languageCode);
                                  if (!context.mounted) return;
                                  messenger.showSnackBar(
                                    SnackBar(
                                      content: Text('${preset.name} added'),
                                    ),
                                  );
                                },
                          icon: const Icon(Icons.add, size: 18),
                          label: const Text('Add'),
                        ),
                      ),
                    );
                  }),
                ],
              );
            },
          ),
          Text('Appearance', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          BlocBuilder<ThemeCubit, ThemeMode>(
            builder: (context, themeMode) {
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment<ThemeMode>(
                        value: ThemeMode.system,
                        label: Text('System'),
                        icon: Icon(Icons.brightness_auto),
                      ),
                      ButtonSegment<ThemeMode>(
                        value: ThemeMode.light,
                        label: Text('Light'),
                        icon: Icon(Icons.light_mode),
                      ),
                      ButtonSegment<ThemeMode>(
                        value: ThemeMode.dark,
                        label: Text('Dark'),
                        icon: Icon(Icons.dark_mode),
                      ),
                    ],
                    selected: <ThemeMode>{themeMode},
                    onSelectionChanged: (selection) {
                      context.read<ThemeCubit>().setThemeMode(selection.first);
                    },
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 24),
          Text(
            'Japa Types & Mantras',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          BlocBuilder<CountCubit, CountState>(
            builder: (context, state) {
              if (state.japaTypes.isEmpty) {
                return const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text('No Japa types added yet.'),
                  ),
                );
              }

              return Column(
                children: state.japaTypes.map((type) {
                  final displayMantra = type.mantraForLocale(languageCode);
                  final hasMantra =
                      displayMantra != null && displayMantra.trim().isNotEmpty;

                  return Card(
                    margin: const EdgeInsets.only(bottom: 10),
                    child: ListTile(
                      title: Text(type.name),
                      subtitle: Text(
                        hasMantra
                            ? 'Mantra: ${displayMantra.trim()}\n${type.beadsPerMala} beads/mala • Pradakshine: ${type.hasPradakshine ? 'Yes' : 'No'}'
                            : 'No mantra set\n${type.beadsPerMala} beads/mala • Pradakshine: ${type.hasPradakshine ? 'Yes' : 'No'}',
                      ),
                      isThreeLine: true,
                      trailing: IconButton(
                        icon: const Icon(Icons.edit_outlined),
                        tooltip: 'Edit Japa',
                        onPressed: () => _showEditJapaDialog(context, type),
                      ),
                      onTap: () => _showEditJapaDialog(context, type),
                    ),
                  );
                }).toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _EditJapaTypeDialog extends StatefulWidget {
  final JapaType japaType;
  final Future<void> Function(JapaType updated) onSave;

  const _EditJapaTypeDialog({required this.japaType, required this.onSave});

  @override
  State<_EditJapaTypeDialog> createState() => _EditJapaTypeDialogState();
}

class _EditJapaTypeDialogState extends State<_EditJapaTypeDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _enMantraController;
  late final TextEditingController _hiMantraController;
  late final TextEditingController _knMantraController;
  late final TextEditingController _beadsController;
  late bool _hasPradakshine;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.japaType.name);
    _enMantraController = TextEditingController(
      text: widget.japaType.localizedMantras['en'] ?? '',
    );
    _hiMantraController = TextEditingController(
      text: widget.japaType.localizedMantras['hi'] ?? '',
    );
    _knMantraController = TextEditingController(
      text: widget.japaType.localizedMantras['kn'] ?? '',
    );
    _beadsController = TextEditingController(
      text: widget.japaType.beadsPerMala.toString(),
    );
    _hasPradakshine = widget.japaType.hasPradakshine;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _enMantraController.dispose();
    _hiMantraController.dispose();
    _knMantraController.dispose();
    _beadsController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;

    final mantras = <String, String>{
      if (_enMantraController.text.trim().isNotEmpty)
        'en': _enMantraController.text.trim(),
      if (_hiMantraController.text.trim().isNotEmpty)
        'hi': _hiMantraController.text.trim(),
      if (_knMantraController.text.trim().isNotEmpty)
        'kn': _knMantraController.text.trim(),
    };

    final beads =
        int.tryParse(_beadsController.text.trim()) ??
        widget.japaType.beadsPerMala;

    final updated = widget.japaType.copyWith(
      name: name,
      localizedMantras: mantras,
      beadsPerMala: beads > 0 ? beads : 108,
      hasPradakshine: _hasPradakshine,
    );

    Navigator.of(context).pop();
    await widget.onSave(updated);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Edit Japa Type'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Japa Name',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            MantraInputs(
              enController: _enMantraController,
              hiController: _hiMantraController,
              knController: _knMantraController,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _beadsController,
              decoration: const InputDecoration(
                labelText: 'Beads per Mala',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Include Pradakshine'),
              value: _hasPradakshine,
              onChanged: (value) => setState(() => _hasPradakshine = value),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(onPressed: _submit, child: const Text('Save')),
      ],
    );
  }
}
