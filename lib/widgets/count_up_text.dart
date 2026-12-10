import 'package:flutter/material.dart';

/// A whole number that counts up from 0 (or from its previous value) to
/// [value] when it first appears or changes.
class CountUpText extends StatelessWidget {
  final int value;
  final TextStyle style;
  final Duration duration;

  const CountUpText({
    super.key,
    required this.value,
    required this.style,
    this.duration = const Duration(milliseconds: 1100),
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: value.toDouble()),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => Text('${v.round()}', style: style),
    );
  }
}
