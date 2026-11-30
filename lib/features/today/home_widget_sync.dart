import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import 'home_widget_snapshot.dart';

/// Keeps the Home Screen widget in step with the app: on launch, whenever
/// Today's data changes, and when the app comes back, since it may be a new day.
class HomeWidgetSync extends ConsumerStatefulWidget {
  const HomeWidgetSync({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<HomeWidgetSync> createState() => _HomeWidgetSyncState();
}

class _HomeWidgetSyncState extends ConsumerState<HomeWidgetSync> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    ref.listenManual(homeWidgetSnapshotProvider, (_, snapshot) {
      if (snapshot != null) ref.read(homeWidgetProvider).update(snapshot);
    }, fireImmediately: true);
    _lifecycle = AppLifecycleListener(onResume: () => ref.invalidate(homeWidgetSnapshotProvider));
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
