import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Whether neFaRec may add workouts to Apple Health on this device.
enum HealthAccess { unavailable, notDetermined, denied, authorized }

/// Adds finished workouts to Apple Health as strength training. It only
/// writes; it never reads Health data. Off the iPhone and iPad it does nothing.
class HealthService {
  const HealthService();

  static const _channel = MethodChannel('nefarec/health');

  Future<HealthAccess> status() => _access('status');

  /// Shows Apple's permission sheet the first time. After that, the answer
  /// can only be changed in the Health app.
  Future<HealthAccess> requestAccess() => _access('requestAccess');

  Future<HealthAccess> _access(String method) async {
    if (!Platform.isIOS) return HealthAccess.unavailable;
    try {
      final name = await _channel.invokeMethod<String>(method);
      return HealthAccess.values.firstWhere(
        (a) => a.name == name,
        orElse: () => HealthAccess.unavailable,
      );
    } catch (e) {
      debugPrint('health unavailable: $e');
      return HealthAccess.unavailable;
    }
  }

  Future<bool> saveWorkout({required DateTime start, required DateTime end}) async {
    if (!Platform.isIOS || !end.isAfter(start)) return false;
    try {
      final saved = await _channel.invokeMethod<bool>('saveWorkout', {
        'start': start.millisecondsSinceEpoch.toDouble(),
        'end': end.millisecondsSinceEpoch.toDouble(),
      });
      return saved ?? false;
    } catch (e) {
      // Access may have been turned off in the Health app since.
      debugPrint('health save failed: $e');
      return false;
    }
  }
}

/// The span saved to Health: from the start to the finish, unless the
/// workout was left open for hours (finished the next morning, say). Then it
/// ends a minute after the last ticked set.
(DateTime, DateTime) healthSpan(DateTime start, DateTime end, {DateTime? lastSet}) {
  final leftOpen = end.difference(start) > const Duration(hours: 4);
  if (leftOpen && lastSet != null && lastSet.isAfter(start)) {
    final trimmed = lastSet.add(const Duration(minutes: 1));
    return (start, trimmed.isBefore(end) ? trimmed : end);
  }
  return (start, end);
}
