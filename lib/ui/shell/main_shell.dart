import 'package:material_ui/material_ui.dart';

import '../collections/collections_screen.dart';
import '../rapid_log/rapid_log_screen.dart';
import '../timeline/timeline_screen.dart';
import '../week/week_screen.dart';

/// Windows narrower than this keep the phone layout with a bottom bar.
const railBreakpoint = 720.0;

/// Windows at least this wide show Today and Week side by side.
const twoPaneBreakpoint = 1100.0;

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  // Today (0) and Week (2) share the window when it is wide.
  static const _today = 0;
  static const _week = 2;

  late final _screens = [
    const RapidLogScreen(),
    const TimelineScreen(),
    // Choosing a day in Week goes to it on Today. When both are on screen
    // already, there is nothing to switch.
    WeekScreen(onOpenDay: _openToday),
    const CollectionsScreen(),
  ];

  bool _twoPane = false;

  void _openToday() {
    if (_twoPane) return;
    setState(() => _index = _today);
  }

  static const _destinations = [
    (Icons.today, 'Today'),
    (Icons.view_timeline_outlined, 'Timeline'),
    (Icons.calendar_view_week_outlined, 'Week'),
    (Icons.folder_outlined, 'Collections'),
  ];

  Widget _body(bool twoPane) {
    if (twoPane && (_index == _today || _index == _week)) {
      return Row(
        children: [
          Expanded(child: _screens[_today]),
          VerticalDivider(width: 1, color: Theme.of(context).dividerColor),
          Expanded(child: _screens[_week]),
        ],
      );
    }
    return IndexedStack(index: _index, children: _screens);
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final useRail = width >= railBreakpoint;
    _twoPane = width >= twoPaneBreakpoint;

    if (!useRail) {
      return Scaffold(
        body: _body(false),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (index) => setState(() => _index = index),
          destinations: [
            for (final (icon, label) in _destinations)
              NavigationDestination(icon: Icon(icon), label: label),
          ],
        ),
      );
    }

    // Larger text needs a wider rail for its labels.
    final textScale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.5);

    return Scaffold(
      body: Row(
        children: [
          SafeArea(
            child: NavigationRail(
              minWidth: 88 * textScale,
              selectedIndex: _index,
              onDestinationSelected: (index) => setState(() => _index = index),
              labelType: NavigationRailLabelType.all,
              destinations: [
                for (final (icon, label) in _destinations)
                  NavigationRailDestination(
                    icon: Icon(icon),
                    label: Text(label),
                  ),
              ],
            ),
          ),
          Expanded(child: _body(_twoPane)),
        ],
      ),
    );
  }
}
