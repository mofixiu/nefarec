import 'package:flutter/widgets.dart';
import 'package:paper_kit/paper_kit.dart';

/// On an iPad, neFaRec keeps a column in the middle of the page, on the same
/// paper, so cards, the workout pager and sheets keep their shape instead of
/// stretching across the screen. Phones, and narrow iPad split views, get the
/// app as it is.
class WideLayout extends StatelessWidget {
  const WideLayout({super.key, required this.child});
  final Widget child;

  static const columnWidth = 600.0;

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final tablet = mq.size.shortestSide >= 600;
    if (!tablet || mq.size.width < columnWidth + 120) return child;
    return PaperBackground(
      child: Center(
        child: SizedBox(
          width: columnWidth,
          child: MediaQuery(
            data: mq.copyWith(size: Size(columnWidth, mq.size.height)),
            child: child,
          ),
        ),
      ),
    );
  }
}
