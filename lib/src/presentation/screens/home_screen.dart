import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:vibration/vibration.dart';

import '../../data/data_sources/local/count_db.dart';
import '../../domain/models/japa_preset.dart';
import '../cubit/count_cubit.dart';
import '../cubit/locale_cubit.dart';
import '../widgets/mantra_inputs.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  Future<void> _onShareDatabase(BuildContext context) async {
    final db = context.read<CountDb>();
    final messenger = ScaffoldMessenger.of(context);

    try {
      final file = await db.prepareDatabaseExportFile();
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'application/octet-stream')],
          subject: 'Japa Tracker Database Backup',
          text: 'Backup of count_local.db',
        ),
      );
    } catch (e) {
      if (!context.mounted) return;
      messenger.showSnackBar(SnackBar(content: Text('Export failed: $e')));
    }
  }

  Future<void> _onSave(BuildContext context) async {
    final cubit = context.read<CountCubit>();
    await cubit.saveSessionCounts();

    if (!context.mounted) return;

    final state = cubit.state;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();

    if (state.status == CountStatus.error && state.errorMessage != null) {
      messenger.showSnackBar(
        SnackBar(content: Text('Error: ${state.errorMessage}')),
      );
    } else {
      messenger.showSnackBar(const SnackBar(content: Text('Saved')));
    }
  }

  Future<void> _showAddJapaTypeDialog(BuildContext context) async {
    final cubit = context.read<CountCubit>();

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return _AddJapaTypeDialog(
          onAdd:
              ({
                required String name,
                Map<String, String>? localizedMantras,
                String? mantraText,
                required int beadsPerMala,
                required bool hasPradakshine,
              }) async {
                await cubit.addJapaType(
                  name: name,
                  localizedMantras: localizedMantras,
                  mantraText: mantraText,
                  beadsPerMala: beadsPerMala,
                  hasPradakshine: hasPradakshine,
                );
              },
        );
      },
    );
  }

  Future<void> _onReset(BuildContext context) async {
    final cubit = context.read<CountCubit>();
    final state = cubit.state;

    final hasUnsaved =
        state.sessionJapaCount > 0 || state.sessionPradakshineCount > 0;
    if (!hasUnsaved) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Reset Unsaved Counts?'),
        content: Text(
          'Clear ${state.sessionJapaCount} unsaved Japa'
          '${state.includePradakshine ? ' and ${state.sessionPradakshineCount} unsaved Pradakshine' : ''}'
          ' for ${state.selectedJapaType?.name ?? 'this Japa'}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      cubit.resetSessionCounts();
    }
  }

  @override
  Widget build(BuildContext context) {
    final languageCode = context.watch<LocaleCubit>().state.languageCode;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: const Text('Home'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_circle_outline),
            tooltip: 'Add Japa Type',
            onPressed: () => _showAddJapaTypeDialog(context),
          ),
          IconButton(
            icon: const Icon(Icons.share),
            tooltip: 'Share / Export DB',
            onPressed: () => _onShareDatabase(context),
          ),
          BlocBuilder<CountCubit, CountState>(
            buildWhen: (prev, curr) =>
                prev.sessionJapaCount != curr.sessionJapaCount ||
                prev.sessionPradakshineCount != curr.sessionPradakshineCount ||
                prev.status != curr.status,
            builder: (context, state) {
              final hasUnsaved =
                  state.sessionJapaCount > 0 ||
                  state.sessionPradakshineCount > 0;
              final isSaving = state.status == CountStatus.saving;

              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextButton.icon(
                    onPressed: (!hasUnsaved || isSaving)
                        ? null
                        : () => _onReset(context),
                    icon: const Icon(Icons.refresh, size: 18),
                    label: const Text('Reset'),
                  ),
                  const SizedBox(width: 4),
                  ElevatedButton(
                    onPressed: (!hasUnsaved || isSaving)
                        ? null
                        : () => _onSave(context),
                    child: Text(isSaving ? 'Saving...' : 'Save'),
                  ),
                ],
              );
            },
          ),
          const SizedBox(width: 10),
        ],
      ),
      body: BlocBuilder<CountCubit, CountState>(
        builder: (context, state) {
          if (state.status == CountStatus.loading && state.japaTypes.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state.japaTypes.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'No Japa types configured yet.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: state.status == CountStatus.saving
                          ? null
                          : () async {
                              final cubit = context.read<CountCubit>();
                              final messenger = ScaffoldMessenger.of(context);
                              final added = await cubit.addJapaPresets(
                                kDefaultJapaPresets,
                              );
                              if (!context.mounted) return;
                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text('Loaded $added default Japas'),
                                ),
                              );
                            },
                      icon: const Icon(Icons.playlist_add),
                      label: const Text('Load Default Japas'),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () => _showAddJapaTypeDialog(context),
                      icon: const Icon(Icons.add),
                      label: const Text('Add Custom Japa'),
                    ),
                  ],
                ),
              ),
            );
          }

          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                DropdownButtonFormField<int>(
                  initialValue: state.selectedJapaTypeId,
                  decoration: const InputDecoration(
                    labelText: 'Select Japa',
                    border: OutlineInputBorder(),
                  ),
                  items: state.japaTypes
                      .where((type) => type.id != null)
                      .map(
                        (type) => DropdownMenuItem<int>(
                          value: type.id,
                          child: Text(type.name),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      context.read<CountCubit>().selectJapaType(value);
                    }
                  },
                ),
                const SizedBox(height: 36),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    Column(
                      children: [
                        Text(
                          'Japa : ${state.totalJapaCount}',
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        if (state.sessionJapaCount > 0)
                          Text(
                            '(+${state.sessionJapaCount} unsaved)',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        Text(
                          'Malas : ${state.completedMalas}',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                    if (state.includePradakshine)
                      Column(
                        children: [
                          Text(
                            'Pradakshine : ${state.totalPradakshineCount}',
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          if (state.sessionPradakshineCount > 0)
                            Text(
                              '(+${state.sessionPradakshineCount} unsaved)',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: 28),
                if (state.canShowMantra) ...[
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Mantra reference'),
                      FilterChip(
                        label: Text(
                          state.showMantra ? 'Hide Mantra' : 'Show Mantra',
                        ),
                        selected: state.showMantra,
                        onSelected: (_) =>
                            context.read<CountCubit>().toggleShowMantra(),
                      ),
                    ],
                  ),
                  if (state.showMantra && state.activeMantraText != null) ...[
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Text(
                            state.selectedJapaType?.mantraForLocale(
                                  languageCode,
                                ) ??
                                '',
                            style: Theme.of(context).textTheme.titleMedium,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
                // ElevatedButton(
                //   onPressed: () {
                //     Navigator.of(context).push(
                //       MaterialPageRoute(
                //         builder: (context) => const DetailsScreen(),
                //       ),
                //     );
                //   },
                //   child: const Text('Details Page'),
                // ),
              ],
            ),
          );
        },
      ),
      floatingActionButton: BlocConsumer<CountCubit, CountState>(
        listenWhen: (previous, current) {
          final prevCount =
              previous.unsavedJapaCounts[previous.selectedJapaTypeId] ?? 0;
          final currCount =
              current.unsavedJapaCounts[previous.selectedJapaTypeId] ?? 0;
          final beads = current.selectedJapaType?.beadsPerMala ?? 108;
          return beads > 0 && currCount > prevCount && currCount % beads == 0;
        },
        listener: (context, state) async {
          if (await Vibration.hasVibrator() == true) {
            await Vibration.vibrate(duration: 500);
          }
        },
        buildWhen: (prev, curr) =>
            prev.selectedJapaTypeId != curr.selectedJapaTypeId ||
            prev.includePradakshine != curr.includePradakshine,
        builder: (context, state) {
          if (state.selectedJapaTypeId == null) {
            return const SizedBox.shrink();
          }
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(width: 30),
              FloatingActionButton.extended(
                heroTag: 'japa_add',
                onPressed: () => context.read<CountCubit>().increaseJapa(),
                tooltip: 'Add Japa',
                icon: const Icon(Icons.add),
                label: const Text('Japa'),
              ),
              if (state.includePradakshine) ...[
                const Spacer(),
                FloatingActionButton.extended(
                  heroTag: 'pradakshine_add',
                  onPressed: () =>
                      context.read<CountCubit>().increasePradakshine(),
                  tooltip: 'Add Pradakshine',
                  icon: const Icon(Icons.add),
                  label: const Text('Pradakshine'),
                ),
              ],
              const SizedBox(width: 16),
            ],
          );
        },
      ),
    );
  }
}

class _AddJapaTypeDialog extends StatefulWidget {
  final Future<void> Function({
    required String name,
    Map<String, String>? localizedMantras,
    String? mantraText,
    required int beadsPerMala,
    required bool hasPradakshine,
  })
  onAdd;

  const _AddJapaTypeDialog({required this.onAdd});

  @override
  State<_AddJapaTypeDialog> createState() => _AddJapaTypeDialogState();
}

class _AddJapaTypeDialogState extends State<_AddJapaTypeDialog> {
  final _nameController = TextEditingController();
  final _enMantraController = TextEditingController();
  final _hiMantraController = TextEditingController();
  final _knMantraController = TextEditingController();
  final _beadsController = TextEditingController(text: '108');
  bool _hasPradakshine = false;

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

    final beads = int.tryParse(_beadsController.text.trim()) ?? 108;
    final mantras = <String, String>{
      if (_enMantraController.text.trim().isNotEmpty)
        'en': _enMantraController.text.trim(),
      if (_hiMantraController.text.trim().isNotEmpty)
        'hi': _hiMantraController.text.trim(),
      if (_knMantraController.text.trim().isNotEmpty)
        'kn': _knMantraController.text.trim(),
    };
    final hasPradakshine = _hasPradakshine;

    Navigator.of(context).pop();

    await widget.onAdd(
      name: name,
      localizedMantras: mantras.isEmpty ? null : mantras,
      beadsPerMala: beads > 0 ? beads : 108,
      hasPradakshine: hasPradakshine,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add Japa Type'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Japa Name',
                hintText: 'e.g., Gayatri Mantra',
              ),
              autofocus: true,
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
              decoration: const InputDecoration(labelText: 'Beads per Mala'),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Include Pradakshine'),
              value: _hasPradakshine,
              onChanged: (value) {
                setState(() => _hasPradakshine = value);
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(onPressed: _submit, child: const Text('Add')),
      ],
    );
  }
}
