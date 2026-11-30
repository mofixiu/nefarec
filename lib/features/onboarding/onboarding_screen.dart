import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/training.dart';
import '../../core/theme/tokens.dart';
import '../../shared/widgets/controls.dart';
import '../../shared/widgets/surfaces.dart';
import '../../shared/widgets/wordmark.dart';
import '../account/state/account_controller.dart';
import '../settings/settings_controller.dart';

/// First run: the three settings Today uses straight away, asked the way the
/// rest of the app asks things. Today then offers to paste a routine or build
/// a starter plan, so nothing needs explaining up front.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _name = TextEditingController();
  late int _days = ref.read(accountProvider).profile.weeklyTarget;
  late WeightUnit _unit = ref.read(settingsProvider).unit;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  /// Start saves what you chose; Skip keeps the defaults.
  Future<void> _finish({required bool save}) async {
    if (_saving) return;
    setState(() => _saving = true);
    HapticFeedback.mediumImpact();
    FocusScope.of(context).unfocus();
    try {
      if (save) {
        final profile = ref.read(accountProvider).profile;
        await ref
            .read(accountProvider.notifier)
            .saveProfile(profile.copyWith(displayName: _name.text.trim(), weeklyTarget: _days));
      }
    } finally {
      await ref
          .read(settingsProvider.notifier)
          .update((s) => s.copyWith(onboarded: true, unit: save ? _unit : null));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.nefa;
    final heading = Theme.of(context).textTheme.headlineMedium;
    return PaperScaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(NefaSpace.gutter, 12, 8, 0),
              child: Row(
                children: [
                  const NefaLogo(size: 22),
                  const Spacer(),
                  TextButton(
                    onPressed: _saving ? null : () => _finish(save: false),
                    child: Text('Skip', style: NefaType.style(14, 800, color: c.muted)),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.fromLTRB(NefaSpace.gutter, 28, NefaSpace.gutter, 24),
                children: [
                  const Eyebrow('Welcome'),
                  const SizedBox(height: 8),
                  Text(
                    'Before your first workout',
                    style: Theme.of(context).textTheme.displaySmall,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Three quick choices. You can change any of them later in Settings.',
                    style: NefaType.style(14.5, 500, height: 1.5, color: c.muted),
                  ),
                  const SizedBox(height: 32),
                  Text('What should neFaRec call you?', style: heading),
                  TextField(
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.done,
                    style: NefaType.style(18, 700, color: c.ink),
                    cursorColor: c.accent,
                    decoration: InputDecoration(
                      hintText: 'First name (optional)',
                      hintStyle: NefaType.style(16, 500, color: c.faint),
                      enabledBorder: UnderlineInputBorder(
                        borderSide: BorderSide(color: c.rule, width: 1.2),
                      ),
                      focusedBorder: UnderlineInputBorder(
                        borderSide: BorderSide(color: c.accent, width: 1.6),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                  Text('How many days a week?', style: heading),
                  const SizedBox(height: 10),
                  NefaStepper(
                    value: _days,
                    min: 1,
                    max: 7,
                    format: (v) => '$v',
                    onChanged: (v) => setState(() => _days = v.toInt()),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Today counts your sessions against this.',
                    style: NefaType.style(12.5, 500, color: c.muted, height: 1.4),
                  ),
                  const SizedBox(height: 32),
                  Text('Kilograms or pounds?', style: heading),
                  const SizedBox(height: 10),
                  Segmented<WeightUnit>(
                    values: WeightUnit.values,
                    value: _unit,
                    labelOf: (u) => u == WeightUnit.kg ? 'Kilograms' : 'Pounds',
                    onChanged: (u) => setState(() => _unit = u),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(NefaSpace.gutter, 8, NefaSpace.gutter, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  NefaButton(
                    label: 'Start',
                    icon: Icons.arrow_forward_rounded,
                    loading: _saving,
                    onPressed: _saving ? null : () => _finish(save: true),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Your workouts stay on this phone.',
                    style: NefaType.style(12, 600, color: c.faint),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
