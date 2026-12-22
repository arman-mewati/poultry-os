import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/database/app_database.dart';
import '../../core/providers/app_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/glass_components.dart';

class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  final _farmNameCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _ownerCtrl = TextEditingController();
  final _bagSizeCtrl = TextEditingController();
  final _mortThreshCtrl = TextEditingController();
  bool _loaded = false;

  @override
  void dispose() {
    _farmNameCtrl.dispose();
    _locationCtrl.dispose();
    _ownerCtrl.dispose();
    _bagSizeCtrl.dispose();
    _mortThreshCtrl.dispose();
    super.dispose();
  }

  void _syncFromFarm(Farm farm) {
    if (_loaded) return;
    _farmNameCtrl.text = farm.name;
    _locationCtrl.text = farm.location;
    _ownerCtrl.text = farm.ownerName;
    _bagSizeCtrl.text = farm.bagSizeKg.toStringAsFixed(0);
    _mortThreshCtrl.text = farm.mortalityAlertThresholdPct.toStringAsFixed(1);
    _loaded = true;
  }

  @override
  Widget build(BuildContext context) {
    final farm = ref.watch(farmStreamProvider).value;
    final sheds = ref.watch(shedsStreamProvider).value ?? [];
    final strings = ref.watch(stringsProvider);

    if (farm == null) {
      return Scaffold(
        appBar: AppBar(title: Text(strings.settings)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    _syncFromFarm(farm);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: Text(strings.settings)),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          SolidCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Farm Profile',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 12),
                TextField(
                  controller: _farmNameCtrl,
                  decoration: const InputDecoration(labelText: 'Farm Name'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _locationCtrl,
                  decoration: const InputDecoration(labelText: 'Location'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _ownerCtrl,
                  decoration: const InputDecoration(labelText: 'Owner Name'),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _bagSizeCtrl,
                        keyboardType: TextInputType.number,
                        decoration:
                            const InputDecoration(labelText: 'Bag Size (kg)'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _mortThreshCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: const InputDecoration(
                            labelText: 'Mortality Alert %'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () async {
                      await ref.read(farmRepoProvider).updateFarmSettings(
                            farm.copyWith(
                              name: _farmNameCtrl.text.trim(),
                              location: _locationCtrl.text.trim(),
                              ownerName: _ownerCtrl.text.trim(),
                              bagSizeKg:
                                  double.tryParse(_bagSizeCtrl.text.trim()) ??
                                      50.0,
                              mortalityAlertThresholdPct: double.tryParse(
                                      _mortThreshCtrl.text.trim()) ??
                                  2.0,
                            ),
                          );
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Farm settings saved')),
                        );
                      }
                    },
                    child: Text(strings.save),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Language & Notifications
          SolidCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Preferences',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 10),
                Row(
                  children: [
                    const Text('Language:',
                        style: TextStyle(fontWeight: FontWeight.w500)),
                    const SizedBox(width: 12),
                    ChoiceChip(
                      label: const Text('English'),
                      selected: farm.languageCode == 'en',
                      onSelected: (_) => ref
                          .read(farmRepoProvider)
                          .updateFarmSettings(farm.copyWith(languageCode: 'en')),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: const Text('हिन्दी'),
                      selected: farm.languageCode == 'hi',
                      onSelected: (_) => ref
                          .read(farmRepoProvider)
                          .updateFarmSettings(farm.copyWith(languageCode: 'hi')),
                    ),
                  ],
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Local Notifications'),
                  subtitle:
                      const Text('Vaccination, task & mortality alerts'),
                  value: farm.notificationsEnabled,
                  activeTrackColor: AppColors.accent,
                  onChanged: (v) => ref
                      .read(farmRepoProvider)
                      .updateFarmSettings(
                          farm.copyWith(notificationsEnabled: v)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Sheds Management
          SolidCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Farm Sheds (${sheds.length})',
                        style: Theme.of(context).textTheme.titleMedium),
                    TextButton.icon(
                      onPressed: () => _showAddShedSheet(context, farm.id),
                      icon: const Icon(LucideIcons.plus, size: 16),
                      label: const Text('Add Shed'),
                    ),
                  ],
                ),
                ...sheds.map((s) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(LucideIcons.warehouse,
                          color: AppColors.primary, size: 19),
                      title: Text(s.name),
                      subtitle: Text('Capacity: ${s.capacity} birds'),
                    )),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Backup & Restore
          SolidCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(strings.backupRestore,
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 6),
                const Text(
                  'Export a full offline JSON backup of your farm records, or restore from a previous backup file.',
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _exportBackup(context),
                        icon: const Icon(LucideIcons.download, size: 16),
                        label: const Text('Export Backup'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _restoreBackup(context),
                        icon: const Icon(LucideIcons.upload, size: 16),
                        label: const Text('Restore'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showAddShedSheet(BuildContext context, String farmId) async {
    final nameCtrl = TextEditingController();
    final capCtrl = TextEditingController(text: '2000');
    final formKey = GlobalKey<FormState>();

    await showGlassBottomSheet(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Add Shed', style: Theme.of(ctx).textTheme.titleLarge),
              const SizedBox(height: 14),
              TextFormField(
                controller: nameCtrl,
                decoration:
                    const InputDecoration(labelText: 'Shed Name (e.g. Shed 2)'),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: capCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Bird Capacity'),
                validator: (v) =>
                    (int.tryParse(v ?? '') ?? 0) <= 0 ? 'Invalid' : null,
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    if (!formKey.currentState!.validate()) return;
                    await ref.read(farmRepoProvider).addShed(
                          farmId: farmId,
                          name: nameCtrl.text.trim(),
                          capacity: int.parse(capCtrl.text.trim()),
                        );
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  child: const Text('Save Shed'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _exportBackup(BuildContext context) async {
    try {
      final jsonStr = await ref.read(databaseProvider).exportToJson();
      final dir = await getApplicationDocumentsDirectory();
      final ts = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
      final file = File('${dir.path}/poultry_os_backup_$ts.json');
      await file.writeAsString(jsonStr);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          subject: 'PoultryOS Backup ($ts)',
        ),
      );
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Backup failed: $e')),
        );
      }
    }
  }

  Future<void> _restoreBackup(BuildContext context) async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (result.isEmpty || result.first.path == null) return;
    if (!context.mounted) return;

    final confirm = await showConfirmDialog(
      context: context,
      title: 'Restore Backup?',
      message:
          'This will replace your current local database with the selected backup file.',
      confirmLabel: 'Restore',
      isDanger: true,
    );
    if (!confirm) return;

    try {
      final jsonStr = await File(result.first.path!).readAsString();
      await ref.read(databaseProvider).importFromJson(jsonStr);
      _loaded = false;
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Backup restored successfully')),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Restore failed: $e')),
        );
      }
    }
  }
}
