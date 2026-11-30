import 'dart:math' as math;

import '../../../core/models/training.dart';
import 'progression.dart';

/// Short names for the effort buttons.
String effortLabel(Effort e) => switch (e) {
  Effort.easy => 'Easy',
  Effort.good => 'Good',
  Effort.hard => 'Hard',
  Effort.tooHeavy => 'Too heavy',
};

/// What each one means, for people who've never heard of "reps in reserve".
String effortHint(Effort e) => switch (e) {
  Effort.easy => '4+ more in you',
  Effort.good => '2–3 more',
  Effort.hard => '1 more, or none',
  Effort.tooHeavy => 'couldn’t finish',
};

/// The weight for your next set, from how the last one felt.
class NextWeight {
  const NextWeight(this.weight, this.reason);
  final double weight;

  /// Plain-language "because".
  final String reason;
}

/// Adjusts the load after a set you just finished at [weight].
///
/// Easy: add about 5% (at least one realistic jump). Good: stay. Hard: stay,
/// unless you missed the bottom of the rep range. Too heavy: drop about 10%.
/// Returns null for unloaded sets.
NextWeight? nextWeightAfter({
  required Effort effort,
  required double weight,
  required int? reps,
  required SetTarget target,
  required WeightUnit unit,
  String? equipment,
}) {
  if (weight <= 0) return null;
  final step = loadStep(equipment, unit, weight: weight);
  final lightest = lightestLoad(equipment, unit);
  double jump(double share) {
    final n = (weight * share / step).round();
    return (n < 1 ? 1 : n) * step;
  }

  final missed = reps != null && target.repsMin != null && reps < target.repsMin!;
  final w = formatWeight(weight, unit);
  switch (effort) {
    case Effort.easy:
      if (missed) {
        return NextWeight(weight, 'Felt easy, but short of ${target.repsMin} reps. Stay at $w.');
      }
      final top = target.repsMax;
      if (isBigJump(step, weight) && top != null && reps != null && reps < top) {
        return NextWeight(
          weight,
          'Felt easy. ${formatWeight(step, unit)} more is a big jump from $w, so go for $top reps first.',
        );
      }
      final next = weight + jump(.05);
      return NextWeight(next, 'Felt easy, so go up to ${formatWeight(next, unit)}.');
    case Effort.good:
      return NextWeight(weight, 'Right weight. Stay at $w.');
    case Effort.hard:
      if (missed) {
        final next = math.max(lightest, weight - step);
        if (next >= weight) {
          return NextWeight(
            weight,
            'Hard and short of ${target.repsMin} reps. Stay at $w; fewer reps is fine.',
          );
        }
        return NextWeight(
          next,
          'Hard and short of ${target.repsMin} reps. Drop to ${formatWeight(next, unit)}.',
        );
      }
      return NextWeight(weight, 'Hard but done. Stay at $w and keep your form.');
    case Effort.tooHeavy:
      final next = math.max(lightest, weight - jump(.10));
      if (next >= weight) {
        return NextWeight(
          weight,
          'Too heavy even at $w. Do fewer reps, or swap to an easier version.',
        );
      }
      return NextWeight(next, 'Too heavy. Drop to ${formatWeight(next, unit)}.');
  }
}

/// A first-timer's starting point, by equipment.
String startingWeightTip(String? equipment, WeightUnit unit) {
  final kg = unit == WeightUnit.kg;
  return switch (equipment) {
    'barbell' =>
      'Start with an empty bar: ${kg ? '20 kg, or the 15 kg or 10 kg bars many gyms have' : '45 lb, or a 35 lb or lighter bar'}. Add from there.',
    'e-z curl bar' => 'Start with just the bar. Curls need less than you think.',
    'dumbbell' =>
      'Pick a weight you could lift 15 times. For most beginners that’s ${kg ? '2–8 kg' : '5–15 lb'}, lighter for raises and curls.',
    'kettlebells' =>
      'Start with a light bell or one dumbbell you could lift 15 times, often ${kg ? '4–8 kg' : '10–15 lb'}.',
    'machine' || 'cable' => 'Put the pin in one of the lightest plates on the stack.',
    _ => 'Start light enough to do every rep with good form.',
  };
}
