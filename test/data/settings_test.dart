import 'package:flutter_test/flutter_test.dart';
import 'package:nefarec/core/services/crash_reports.dart';
import 'package:nefarec/features/settings/settings_controller.dart';

void main() {
  test('crash reports are on by default and turning them off survives a save', () {
    expect(const Settings().crashReports, isTrue);
    expect(Settings.fromPrefs(const {}).crashReports, isTrue);
    final off = const Settings().copyWith(crashReports: false);
    expect(Settings.fromPrefs(off.toPrefs()).crashReports, isFalse);
  });

  test('builds without a Sentry key send nothing', () {
    // Tests run without --dart-define=SENTRY_DSN, like local builds.
    expect(CrashReports.dsn, isEmpty);
  });
}
