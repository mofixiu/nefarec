import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nefarec/core/db/database.dart';
import 'package:nefarec/features/import/domain/routine_parser.dart';
import 'package:nefarec/features/library/domain/library_data.dart';
import 'package:nefarec/features/routines/data/routine_repository.dart';
import 'package:nefarec/features/routines/domain/routine_draft.dart';
import 'package:nefarec/features/today/home_widget_snapshot.dart';
import 'package:nefarec/features/today/up_next.dart';
import 'package:nefarec/features/workout/data/session_repository.dart';

void main() {
  late NefaDatabase db;
  late RoutineRepository routines;
  late SessionRepository sessions;
  late RoutineParser parser;

  // A Sunday, so neither day below is planned for it.
  final sunday = DateTime(2026, 11, 29, 9);

  setUpAll(() {
    final data = LibraryData.parse(File('assets/exercises/library.json').readAsStringSync());
    parser = RoutineParser(data.buildIndex());
  });

  setUp(() {
    db = NefaDatabase(NativeDatabase.memory());
    routines = RoutineRepository(db);
    sessions = SessionRepository(db);
  });
  tearDown(() => db.close());

  Future<RoutineDetail> importTwoDays() async {
    const text = '''Monday — Push
Bench press 3 x 8 @ 60kg, rest 120 sec
Overhead press 3 x 10
Wednesday — Pull
Barbell row 4 x 8''';
    final id = await routines.save(RoutineDraft.fromParsed(parser.parse(text), text));
    return (await routines.load(id))!;
  }

  test('the rotation moves on after a workout, and the snapshot says so', () async {
    final detail = await importTwoDays();
    expect(detail.days.map((d) => d.day.name), ['Monday — Push', 'Wednesday — Pull']);

    var history = await sessions.watchHistory().first;
    final first = upNext(all: [detail], rotation: detail, history: history, now: sunday)!;
    expect(first.day.day.name, 'Monday — Push');
    expect(first.planned, isFalse);
    expect(first.eyebrow, startsWith('UP NEXT · '));

    final id = await sessions.start(detail, first.day, now: sunday);
    await sessions.finish(id, at: sunday.add(const Duration(minutes: 50)));
    history = await sessions.watchHistory().first;
    final next = upNext(all: [detail], rotation: detail, history: history, now: sunday)!;
    expect(next.day.day.name, 'Wednesday — Pull');

    final snapshot = homeWidgetSnapshot(
      now: sunday,
      today: next,
      next: next,
      history: history,
      weeklyTarget: 3,
    );
    expect(snapshot['date'], '2026-11-29');
    expect(snapshot['active'], isNull);
    expect(snapshot['today'], {
      'eyebrow': next.eyebrow,
      'title': 'Wednesday — Pull',
      'day': 'DAY 2/2',
      'exercises': 1,
      'sets': 4,
      'minutes': next.estimatedMinutes,
    });
    final week = snapshot['week']! as Map<String, Object?>;
    expect(week['done'], 1);
    expect(week['target'], 3);
    // The week ends at midnight on Monday 30 November.
    expect(week['endsAt'], DateTime(2026, 11, 30).millisecondsSinceEpoch);
    expect((snapshot['last']! as Map)['at'], sunday.millisecondsSinceEpoch);
  });

  test('no routines means nothing up next', () {
    expect(upNext(all: const [], rotation: null, history: const [], now: sunday), isNull);
    final snapshot = homeWidgetSnapshot(now: sunday, history: const [], weeklyTarget: 4);
    expect(snapshot['today'], isNull);
    expect(snapshot['next'], isNull);
    expect(snapshot['last'], isNull);
    expect((snapshot['week']! as Map)['done'], 0);
  });

  test('dayKey pads months and days', () {
    expect(dayKey(DateTime(2027, 1, 5)), '2027-01-05');
  });
}
