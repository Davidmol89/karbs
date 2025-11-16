import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

class FadeInAnimation extends StatelessWidget {
  final Widget child;
  final Duration duration;
  final double beginOpacity;

  const FadeInAnimation({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 500),
    this.beginOpacity = 0.0,
  });

  @override
  Widget build(BuildContext context) {
    return Animate(
      effects: [FadeEffect(begin: beginOpacity, duration: duration)],
      child: child,
    );
  }
}