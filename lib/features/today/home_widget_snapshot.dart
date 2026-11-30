import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/db/database.dart';
import '../../core/providers.dart';
import '../account/state/account_controller.dart';
import '../history/calendar_view.dart' show allRoutineDetailsProvider;
import '../history/domain/analytics.dart' show weekStart;
import '../routines/data/routine_repository.dart';
import '../workout/domain/session_models.dart';
import 'up_next.dart';

/// What the Home Screen widget shows, as plain JSON (read by TodayWidget.swift).
///
/// A plan for today only holds on [now]'s date: after midnight the widget
/// falls back to [next], the rotation's next day, and a new week starts the
/// count again, until the app writes a fresh snapshot.
Map<String, Object?> homeWidgetSnapshot({
  required DateTime now,
  WorkoutSession? active,
  SessionDetail? activeDetail,
  UpNext? today,
  UpNext? next,
  required List<SessionSummary> history,
  required int weeklyTarget,
}) {
  Map<String, Object?>? plan(UpNext? u) => u == null
      ? null
      : {
          'eyebrow': u.eyebrow,
          'title': u.day.day.name,
          'day': u.routine.days.length > 1 ? 'DAY ${u.dayNumber}/${u.routine.days.length}' : null,
          'exercises': u.day.exercises.length,
          'sets': u.day.setCount,
          'minutes': u.estimatedMinutes,
        };
  final monday = weekStart(now);
  final last = history.firstOrNull;
  return {
    'date': dayKey(now),
    'active': active == null
        ? null
        : {
            'title': active.title,
            'done': activeDetail?.doneSets ?? 0,
            'total': activeDetail?.totalSets ?? 0,
            'startedAt': active.startedAt.millisecondsSinceEpoch,
          },
    'today': plan(today),
    'next': plan(next),
    'week': {
      'done': history.where((h) => !h.session.startedAt.isBefore(monday)).length,
      'target': weeklyTarget,
      'endsAt': DateTime(monday.year, monday.month, monday.day + 7).millisecondsSinceEpoch,
    },
    'last': last == null
        ? null
        : {'title': last.session.title, 'at': last.session.startedAt.millisecondsSinceEpoch},
  };
}

/// "2026-11-29": the local date, which the widget compares with its own.
String dayKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

/// The current snapshot, or null while routines and history are loading.
final homeWidgetSnapshotProvider = Provider<Map<String, Object?>?>((ref) {
  final routines = ref.watch(routinesProvider).valueOrNull;
  final history = ref.watch(historyProvider).valueOrNull;
  if (routines == null || history == null) return null;
  final all = ref.watch(allRoutineDetailsProvider).valueOrNull ?? const <RoutineDetail>[];
  final rotation = routines.isEmpty
      ? null
      : ref.watch(routineProvider(routines.first.routine.id)).valueOrNull;
  final active = ref.watch(activeSessionProvider).valueOrNull;
  final activeDetail = active == null ? null : ref.watch(sessionProvider(active.id)).valueOrNull;
  final now = ref.watch(clockProvider)();
  return homeWidgetSnapshot(
    now: now,
    active: active,
    activeDetail: activeDetail,
    today: upNext(all: all, rotation: rotation, history: history, now: now),
    next: upNext(all: const [], rotation: rotation, history: history, now: now),
    history: history,
    weeklyTarget: ref.watch(accountProvider.select((a) => a.profile.weeklyTarget)),
  );
});
