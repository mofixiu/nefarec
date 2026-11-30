import 'package:flutter/material.dart' show DateUtils;

import '../history/calendar_view.dart' show plannedOn;
import '../routines/data/routine_repository.dart';
import '../workout/domain/session_models.dart';

/// The workout the Today screen and the Home Screen widget offer next.
class UpNext {
  const UpNext({required this.routine, required this.day, required this.planned});
  final RoutineDetail routine;
  final DayPlan day;

  /// True when the day is planned for today, rather than next in the rotation.
  final bool planned;

  int get dayNumber => routine.days.indexOf(day) + 1;

  /// "PLANNED TODAY · PUSH PULL LEGS" or "UP NEXT · PUSH PULL LEGS".
  String get eyebrow =>
      '${planned ? 'PLANNED TODAY' : 'UP NEXT'} · ${routine.routine.name}'.toUpperCase();

  /// Sets × (40 s of work + the rest), rounded up to five minutes.
  int get estimatedMinutes {
    var seconds = 0;
    for (final e in day.exercises) {
      for (final s in e.sets) {
        seconds += (s.durationSeconds ?? 40) + (e.exercise.restSeconds ?? 90);
      }
    }
    return ((seconds / 60) / 5).ceil() * 5;
  }
}

/// A day you planned for today wins, unless you already trained it today.
/// Otherwise it's the day after the one you did last in [rotation], the
/// routine at the top of your list.
UpNext? upNext({
  required List<RoutineDetail> all,
  required RoutineDetail? rotation,
  required List<SessionSummary> history,
  required DateTime now,
}) {
  final doneToday = {
    for (final h in history)
      if (DateUtils.isSameDay(h.session.startedAt, now)) h.session.dayId,
  };
  final planned = [
    for (final r in all)
      for (final d in r.days)
        if (plannedOn(d.day.weekdays, now) && !doneToday.contains(d.day.id)) (r, d),
  ].firstOrNull;
  final detail = planned?.$1 ?? rotation;
  if (detail == null || detail.days.isEmpty) return null;

  final last = history.where((h) => h.session.routineId == detail.routine.id).firstOrNull;
  final lastIndex = detail.days.indexWhere((d) => d.day.id == last?.session.dayId);
  final day = planned?.$2 ?? detail.days[(lastIndex + 1) % detail.days.length];
  return UpNext(routine: detail, day: day, planned: planned != null);
}
