import 'package:flutter/material.dart';

/// A decimal number that rolls up to [value] when it first appears (or
/// changes). [from] is where the roll starts (0 by default).
class CountUpNumber extends StatelessWidget {
  final double value;
  final int decimals;
  final TextStyle style;
  final double from;
  final Duration duration;

  const CountUpNumber({
    super.key,
    required this.value,
    required this.style,
    this.decimals = 1,
    this.from = 0,
    this.duration = const Duration(milliseconds: 1200),
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: from, end: value),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => Text(v.toStringAsFixed(decimals), style: style),
    );
  }
}
