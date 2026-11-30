import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nefarec/features/library/domain/library_data.dart';
import 'package:nefarec/features/plans/starter_plan.dart';

void main() {
  final data = LibraryData.parse(File('assets/exercises/library.json').readAsStringSync());
  final library = {for (final r in data.records) r.id: r};

  test('every exercise a plan can use is in the library', () {
    for (final id in starterExerciseIds) {
      expect(library, contains(id), reason: id);
    }
  });

  test('3 days with machines and dumbbells: full body, five moves, no repeats in a day', () {
    final plan = buildStarterPlan(
      days: 3,
      kits: {Kit.machines, Kit.dumbbells},
      brandNew: true,
      library: library,
    );
    expect(plan.days.map((d) => d.name), ['Full body A', 'Full body B', 'Full body C']);
    for (final d in plan.days) {
      expect(d.exercises, hasLength(5));
      final ids = d.exercises.map((e) => e.exerciseId).toList();
      expect(ids.toSet(), hasLength(ids.length));
      expect(d.exercises.every((e) => e.sets == 2), isTrue);
    }
    // Machines first, and day C varies day A's squat.
    expect(plan.days[0].exercises.first.exerciseId, 'Leg_Press');
    expect(plan.days[2].exercises.first.exerciseId, 'Hack_Squat');
    // Mon, Wed, Fri.
    expect(plan.days.map((d) => d.weekdays), [1, 4, 16]);
  });

  test('bodyweight only never asks for equipment', () {
    final plan = buildStarterPlan(
      days: 2,
      kits: {Kit.bodyweight},
      brandNew: false,
      library: library,
    );
    for (final e in plan.days.expand((d) => d.exercises)) {
      expect(library[e.exerciseId]!.equipment, anyOf(isNull, 'body only', 'other'), reason: e.name);
      expect(e.sets, 3);
    }
  });

  test('a barbell gym still covers every movement', () {
    final plan = buildStarterPlan(days: 4, kits: {Kit.barbell}, brandNew: false, library: library);
    expect(plan.days.map((d) => d.name), ['Upper A', 'Lower A', 'Upper B', 'Lower B']);
    expect(plan.days[1].exercises.first.exerciseId, 'Barbell_Squat');
    expect(plan.days.every((d) => d.exercises.length >= 4), isTrue);
  });

  test('timed holds and one-sided moves are set up right', () {
    final plan = buildStarterPlan(days: 2, kits: {Kit.dumbbells}, brandNew: true, library: library);
    final all = plan.days.expand((d) => d.exercises).toList();
    final plank = all.firstWhere((e) => e.exerciseId == 'Plank');
    expect(plank.timed, isTrue);
    expect(plank.target.durationSeconds, 20);
    expect(all.firstWhere((e) => e.exerciseId == 'One-Arm_Dumbbell_Row').perSide, isTrue);
  });

  test('machine plans train the hips and one leg at a time, not leg extensions', () {
    final plan = buildStarterPlan(days: 3, kits: {Kit.machines}, brandNew: true, library: library);
    final ids = plan.days.expand((d) => d.exercises).map((e) => e.exerciseId).toSet();
    expect(ids, contains('Hyperextensions_Back_Extensions'));
    expect(ids, isNot(contains('Leg_Extensions')));
    expect(
      ids.intersection({
        'Bodyweight_Walking_Lunge',
        'Dumbbell_Lunges',
        'Split_Squat_with_Dumbbells',
      }),
      isNotEmpty,
    );
  });

  test('4-day lower days match the upper days and include a glute move', () {
    final plan = buildStarterPlan(days: 4, kits: {Kit.machines}, brandNew: false, library: library);
    final lower = plan.days.where((d) => d.name.startsWith('Lower')).toList();
    final upper = plan.days.where((d) => d.name.startsWith('Upper')).toList();
    for (final d in lower) {
      expect(d.exercises, hasLength(upper.first.exercises.length));
      expect(
        d.exercises.map((e) => e.exerciseId),
        anyElement(isIn(['Thigh_Abductor', 'Pull_Through'])),
      );
    }
  });

  test('never lifted, bodyweight only: incline push-ups, no floor push-ups', () {
    final plan = buildStarterPlan(
      days: 3,
      kits: {Kit.bodyweight},
      brandNew: true,
      library: library,
    );
    final ids = plan.days.expand((d) => d.exercises).map((e) => e.exerciseId).toList();
    expect(ids, contains('Incline_Push-Up'));
    expect(ids, isNot(contains('Pushups')));
  });
}
