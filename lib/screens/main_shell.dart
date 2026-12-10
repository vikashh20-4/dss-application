import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../config/active_config.dart';
import '../core/theme/app_colors.dart';
import '../core/theme/system_bars.dart';
import '../widgets/app_bottom_nav.dart';
import 'alerts_screen.dart';
import 'home_screen.dart';
import 'map_screen.dart';
import 'more_screen.dart';
import 'stations_screen.dart';

/// The main app shell shown after login.
///
/// It holds the bottom navigation and keeps all tab screens alive with an
/// IndexedStack (so switching tabs is instant and keeps each tab's state).
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  // Start on the Home tab (the Dashboard).
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final items = activeConfig.navItems;

    // The index of the Map tab, so Home can jump to it.
    final mapIndex = items.indexWhere((i) => i.id == 'map');

    // The screens, in the same order as the nav items.
    final screens = <Widget>[
      HomeScreen(
        onOpenMap: mapIndex < 0
            ? null
            : () => setState(() => _index = mapIndex),
      ), // Home / Dashboard
      const AlertsScreen(), // Alerts
      const MapScreen(), // Map
      const StationsScreen(), // Stations
      const MoreScreen(), // More
    ];

    // This is the ONLY Scaffold for the inside app. Each tab screen is a plain
    // widget (header + content), so there are no nested Scaffolds. The tab area
    // takes all space above the bottom nav via Expanded.
    //
    // Every page starts with the same navy navbar, which reaches up behind the
    // status bar and handles that top space itself, so the status-bar icons are
    // always light.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: appSystemBars,
      child: Scaffold(
        // The pale brand canvas, so the floating bottom bar sits on the same
        // colour as the page above it.
        backgroundColor: AppColors.brandCanvas,
        body: SafeArea(
          top: false,
          bottom: false,
          child: Column(
            children: [
              Expanded(
                child: Stack(
                  children: [
                    // TickerMode pauses the animations of tabs you can't see
                    // (and plays a tab's entrance when it is first shown).
                    IndexedStack(
                      index: _index,
                      children: [
                        for (var i = 0; i < screens.length; i++)
                          TickerMode(enabled: i == _index, child: screens[i]),
                      ],
                    ),
                    // A navy strip behind the status bar, so its light icons
                    // stay readable when a page scrolls underneath it.
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      height: MediaQuery.of(context).padding.top,
                      child: const ColoredBox(color: AppColors.brandNavyDeep),
                    ),
                  ],
                ),
              ),
              AppBottomNav(
                items: items,
                currentIndex: _index,
                onTap: (i) => setState(() => _index = i),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
