import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

/// Keeps the status-bar icons readable without hiding the header art.
///
/// At rest the navy header (with its wave art) runs right up behind the status
/// bar, like the login page. When the page scrolls and content starts passing
/// under the status bar, a navy strip fades in behind the icons. It only reacts
/// to lists that start at the very top of the screen, so a list that sits below
/// a fixed header (like Stations) never shows it.
class StatusBarScrim extends StatefulWidget {
  final Widget child;

  const StatusBarScrim({super.key, required this.child});

  @override
  State<StatusBarScrim> createState() => _StatusBarScrimState();
}

class _StatusBarScrimState extends State<StatusBarScrim> {
  // How far the page must scroll before the strip is fully shown.
  static const double _fadeDistance = 80;

  double _opacity = 0;

  bool _onScroll(ScrollNotification n) {
    if (n.metrics.axis != Axis.vertical) return false;
    final box = n.context?.findRenderObject();
    if (box is! RenderBox || !box.attached) return false;

    // Only lists whose top edge is under the status bar can scroll under it.
    final topInset = MediaQuery.paddingOf(context).top;
    final listTop = box.localToGlobal(Offset.zero).dy;
    final opacity = listTop < topInset
        ? (n.metrics.pixels / _fadeDistance).clamp(0.0, 1.0)
        : 0.0;

    if ((opacity - _opacity).abs() > 0.02 ||
        (opacity == 0) != (_opacity == 0)) {
      setState(() => _opacity = opacity);
    }
    return false; // let other listeners (pull-to-refresh) see it too
  }

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    return NotificationListener<ScrollNotification>(
      onNotification: _onScroll,
      child: Stack(
        children: [
          widget.child,
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: topInset,
            child: IgnorePointer(
              child: Opacity(
                opacity: _opacity,
                child: const ColoredBox(color: AppColors.brandNavyDeep),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
