import 'package:flutter_test/flutter_test.dart';
import 'package:nefarec/core/db/database.dart';
import 'package:nefarec/core/models/training.dart';
import 'package:nefarec/core/services/health.dart';
import 'package:nefarec/features/settings/settings_controller.dart';
import 'package:nefarec/features/workout/domain/session_models.dart';

final _start = DateTime(2026, 11, 29, 18);

SetLog _set(int i, DateTime? at) => SetLog(
  id: i,
  sessionExerciseId: 1,
  position: i,
  kind: TargetKind.reps,
  unit: WeightUnit.kg,
  reps: 8,
  weight: 40,
  completedAt: at,
);

SessionDetail _session(List<SetLog> sets) =>
    SessionDetail(WorkoutSession(id: 1, title: 'Push A', startedAt: _start, status: 'active'), [
      SessionExerciseDetail(
        const SessionExercise(
          id: 1,
          sessionId: 1,
          name: 'Bench press',
          position: 0,
          perSide: false,
          timed: false,
          skipped: false,
        ),
        sets,
      ),
    ]);

void main() {
  group('healthSpan', () {
    test('a normal workout runs from the start to the finish', () {
      final end = _start.add(const Duration(minutes: 55));
      expect(healthSpan(_start, end, lastSet: end), (_start, end));
    });

    test('a workout left open overnight ends a minute after its last set', () {
      final lastSet = _start.add(const Duration(minutes: 48));
      final nextMorning = _start.add(const Duration(hours: 15));
      expect(healthSpan(_start, nextMorning, lastSet: lastSet), (
        _start,
        lastSet.add(const Duration(minutes: 1)),
      ));
    });

    test('a long workout with no ticked sets keeps its full span', () {
      final end = _start.add(const Duration(hours: 6));
      expect(healthSpan(_start, end), (_start, end));
    });
  });

  test('lastSetAt is the latest ticked set, ignoring open ones', () {
    final early = _start.add(const Duration(minutes: 5));
    final late = _start.add(const Duration(minutes: 40));
    expect(_session([_set(0, late), _set(1, early), _set(2, null)]).lastSetAt, late);
    expect(_session([_set(0, null)]).lastSetAt, isNull);
  });

  test('the Apple Health setting is off by default and survives a save', () {
    expect(const Settings().appleHealth, isFalse);
    expect(Settings.fromPrefs(const {}).appleHealth, isFalse);
    final on = const Settings().copyWith(appleHealth: true);
    expect(Settings.fromPrefs(on.toPrefs()).appleHealth, isTrue);
  });
}
