import 'dart:async';

import 'package:sentry_flutter/sentry_flutter.dart';

/// Crash reports, sent to Sentry. They only go out from builds made with a
/// project key (`--dart-define=SENTRY_DSN=...`) and while the "Send crash
/// reports" setting is on. Local builds have no key, so they send nothing.
///
/// A report holds the error, the code that failed, the phone model and iOS
/// version. No workouts, photos, screenshots, names or IP addresses.
abstract final class CrashReports {
  static const dsn = String.fromEnvironment('SENTRY_DSN');

  /// Mirrors the setting; checked as each report is about to leave.
  static bool enabled = true;

  static Future<void> start(FutureOr<void> Function() runApp) async {
    if (dsn.isEmpty) {
      await runApp();
      return;
    }
    await SentryFlutter.init((options) {
      options.dsn = dsn;
      options.sendDefaultPii = false;
      options.tracesSampleRate = 0;
      options.enableAutoSessionTracking = false;
      options.attachScreenshot = false;
      options.beforeSend = (event, hint) => enabled ? event : null;
    }, appRunner: runApp);
  }
}
