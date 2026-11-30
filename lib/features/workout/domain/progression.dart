import 'dart:math' as math;

import '../../../core/db/database.dart';
import '../../../core/models/training.dart';
import 'session_models.dart';

/// A rule-based nudge for today's sets, from what you did last time.
///
/// Double progression: earn every rep in the range first, then add load and
/// drop back to the bottom of the range. Never suggests a change when the
/// last session is too thin to judge.
class Suggestion {
  const Suggestion({required this.reason, this.weight, this.reps, this.seconds});

  final double? weight;
  final int? reps;
  final int? seconds;

  /// Plain-language "because": shown under the suggestion.
  final String reason;

  bool get addsLoad => weight != null;

  String label(WeightUnit unit) {
    if (seconds != null) return formatClock(Duration(seconds: seconds!));
    final r = reps == null ? '' : ' × $reps';
    if (weight != null) return '${formatWeight(weight, unit)}$r';
    return '${reps ?? '?'} reps';
  }
}

/// Load jumps that are realistic for the kit you are using and how heavy it
/// already is: light dumbbells and kettlebells come in smaller jumps.
double loadStep(String? equipment, WeightUnit unit, {double weight = double.infinity}) {
  final kg = unit == WeightUnit.kg;
  return switch (equipment) {
    'dumbbell' => kg ? (weight < 10 ? 1 : 2) : (weight < 25 ? 2.5 : 5),
    'kettlebells' => kg ? (weight < 12 ? 2 : 4) : (weight < 25 ? 5 : 8),
    'barbell' || 'e-z curl bar' => kg ? 2.5 : 5,
    'cable' || 'machine' => kg ? 2.5 : 5,
    _ => kg ? 2.5 : 5,
  };
}

/// The lightest load worth suggesting for loaded work: one small step, never 0.
double lightestLoad(String? equipment, WeightUnit unit) => loadStep(equipment, unit, weight: 0);

/// One jump is more than a tenth of the load, so more reps should come first.
bool isBigJump(double step, double weight) => weight > 0 && step > weight * .10;

Suggestion? suggestNext({
  required PreviousPerformance? previous,
  required SetTarget target,
  required int plannedSets,
  String? equipment,
}) {
  final prev = previous?.sets.where((s) => s.isDone).toList() ?? const <SetLog>[];
  // Fewer than half the planned sets last time: not enough to judge.
  if (prev.isEmpty || prev.length * 2 < plannedSets) return null;

  if (target.isTimed) {
    final goal = target.durationSeconds!;
    final held = prev.map((s) => s.durationSeconds ?? 0).toList();
    if (held.every((h) => h >= goal)) {
      return Suggestion(
        seconds: goal + 5,
        reason:
            'You held ${formatClock(Duration(seconds: goal))} on every set last time. Try 5 seconds more.',
      );
    }
    return null;
  }

  final weights = prev.map((s) => s.weight ?? 0).toList();
  final top = weights.reduce((a, b) => a > b ? a : b);
  final unit = prev.first.unit;
  final reps = prev.map((s) => s.reps ?? 0).toList();
  final minReps = reps.reduce((a, b) => a < b ? a : b);
  final best = reps.reduce((a, b) => a > b ? a : b);

  if (target.kind == TargetKind.failure) {
    return Suggestion(
      weight: top > 0 ? top : null,
      reps: best + 1,
      reason: 'Your best set last time was $best. Beat it by one.',
    );
  }

  final low = target.repsMin ?? 1;
  final high = target.repsMax ?? low;
  final allAtTop = reps.every((r) => r >= high);

  if (top <= 0) {
    // Bodyweight: progress by reps only.
    if (allAtTop) {
      return Suggestion(reps: high + 1, reason: 'Every set reached $high last time. Add a rep.');
    }
    return Suggestion(
      reps: (minReps + 1).clamp(low, high),
      reason: 'Lowest set last time was $minReps. Bring it up by one.',
    );
  }

  final atTopWeight = prev.where((s) => (s.weight ?? 0) == top).toList();
  // How the sets felt beats the rep count: too heavy last time means come
  // down; every set easy means go up, even short of the top of the range.
  final step = loadStep(equipment, unit, weight: top);
  if (atTopWeight.any((s) => s.effort == Effort.tooHeavy)) {
    final next = math.max(lightestLoad(equipment, unit), top - step);
    if (next >= top) {
      return Suggestion(
        weight: top,
        reps: low,
        reason:
            'It felt too heavy at ${formatWeight(top, unit)}, the lightest step. '
            'Aim for $low reps, or swap to an easier version.',
      );
    }
    return Suggestion(
      weight: next,
      reps: low,
      reason:
          'It felt too heavy at ${formatWeight(top, unit)} last time. '
          'Start at ${formatWeight(next, unit)}.',
    );
  }
  if (prev.every((s) => s.effort == Effort.easy) && minReps >= low) {
    if (isBigJump(step, top) && minReps < high) {
      return Suggestion(
        weight: top,
        reps: high,
        reason:
            'Every set felt easy at ${formatWeight(top, unit)}. Adding ${formatWeight(step, unit)} '
            'is a big jump from there, so aim for $high reps first.',
      );
    }
    final next = top + step;
    return Suggestion(
      weight: next,
      reps: low,
      reason: 'Every set felt easy at ${formatWeight(top, unit)} last time. Add load.',
    );
  }
  final topRepsOk = atTopWeight.every((s) => (s.reps ?? 0) >= high);
  if (allAtTop || (topRepsOk && atTopWeight.length * 2 >= plannedSets)) {
    final next = top + step;
    return Suggestion(
      weight: next,
      reps: low,
      reason:
          'You hit $high reps on every set at ${formatWeight(top, unit)}. '
          'Add load and start again at $low.',
    );
  }
  return Suggestion(
    weight: top,
    reps: (minReps + 1).clamp(low, high),
    reason:
        'Same load as last time. Your lowest set was $minReps; '
        'aim for ${(minReps + 1).clamp(low, high)} before adding weight.',
  );
}
