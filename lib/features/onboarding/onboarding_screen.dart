import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/providers/app_providers.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/glass_components.dart';

class SplashGateScreen extends ConsumerWidget {
  const SplashGateScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final farmAsync = ref.watch(farmStreamProvider);

    return farmAsync.when(
      loading: () => const _SplashView(),
      error: (_, __) => const OnboardingScreen(),
      data: (farm) {
        if (farm != null && farm.onboardingCompleted) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) context.go('/home');
          });
          return const _SplashView();
        }
        return const OnboardingScreen();
      },
    );
  }
}

class _SplashView extends StatelessWidget {
  const _SplashView();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(24),
              ),
              child: const Icon(
                LucideIcons.bird,
                color: Colors.white,
                size: 38,
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'PoultryOS',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
                letterSpacing: -0.6,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Smart Poultry Farm Operations',
              style: TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _farmNameCtrl = TextEditingController(text: 'Sunrise Poultry Farm');
  final _locationCtrl = TextEditingController(text: 'Pune, Maharashtra');
  final _ownerCtrl = TextEditingController(text: 'Rajesh Sharma');
  final _shedCtrl = TextEditingController(text: 'Shed 1');
  final _capacityCtrl = TextEditingController(text: '2500');
  String _lang = 'en';
  bool _seedDemo = true;
  bool _saving = false;

  @override
  void dispose() {
    _farmNameCtrl.dispose();
    _locationCtrl.dispose();
    _ownerCtrl.dispose();
    _shedCtrl.dispose();
    _capacityCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final repo = ref.read(farmRepoProvider);
      final farm = await repo.ensureDefaultFarm(
        name: _farmNameCtrl.text.trim(),
        location: _locationCtrl.text.trim(),
        ownerName: _ownerCtrl.text.trim(),
        firstShedName: _shedCtrl.text.trim(),
        firstShedCapacity: int.tryParse(_capacityCtrl.text.trim()) ?? 2000,
        languageCode: _lang,
      );
      if (_seedDemo) {
        final sheds = await (repo.db.select(repo.db.sheds)
              ..where((t) => t.farmId.equals(farm.id)))
            .get();
        if (sheds.isNotEmpty) {
          await repo.seedSampleData(farm.id, sheds.first.id);
        }
      }
      if (mounted) context.go('/home');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      decoration: BoxDecoration(
                        color: AppColors.primary,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        LucideIcons.bird,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Welcome to PoultryOS',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          'Set up your farm workspace in seconds',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                SolidCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Farm Profile',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _farmNameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Farm Name',
                          prefixIcon: Icon(LucideIcons.warehouse, size: 18),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Enter farm name'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _locationCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Location / City',
                          prefixIcon: Icon(LucideIcons.mapPin, size: 18),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Enter location'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _ownerCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Owner Name',
                          prefixIcon: Icon(LucideIcons.user, size: 18),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Enter owner name'
                            : null,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                SolidCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'First Shed & Preferences',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: TextFormField(
                              controller: _shedCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Shed Name',
                              ),
                              validator: (v) => (v == null || v.trim().isEmpty)
                                  ? 'Required'
                                  : null,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextFormField(
                              controller: _capacityCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Capacity',
                              ),
                              validator: (v) =>
                                  (int.tryParse(v ?? '') ?? 0) <= 0
                                      ? 'Invalid'
                                      : null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          const Text(
                            'Language:',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w500,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          ChoiceChip(
                            label: const Text('English'),
                            selected: _lang == 'en',
                            onSelected: (_) => setState(() => _lang = 'en'),
                          ),
                          const SizedBox(width: 8),
                          ChoiceChip(
                            label: const Text('हिन्दी'),
                            selected: _lang == 'hi',
                            onSelected: (_) => setState(() => _lang = 'hi'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      SwitchListTile.adaptive(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Load sample farm data',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: const Text(
                          'Includes 1 active broiler batch, 7 days of logs, feed stock & tasks',
                          style: TextStyle(fontSize: 12),
                        ),
                        value: _seedDemo,
                        activeTrackColor: AppColors.accent,
                        onChanged: (v) => setState(() => _seedDemo = v),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _saving ? null : _submit,
                    child: _saving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Launch Farm Dashboard'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
