import 'dart:math' as math;
import 'package:flutter/material.dart';

/// A premium, custom "evil" spinning/pulsing spade loader.
class EvilSpadeLoader extends StatefulWidget {
  final double size;
  final String message;

  const EvilSpadeLoader({
    Key? key,
    this.size = 64,
    this.message = 'Loading...',
  }) : super(key: key);

  @override
  State<EvilSpadeLoader> createState() => _EvilSpadeLoaderState();
}

class _EvilSpadeLoaderState extends State<EvilSpadeLoader> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _rotation;
  late Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();

    _rotation = Tween<double>(begin: 0.0, end: 2.0 * math.pi).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 1.0, curve: Curves.easeInOutBack),
      ),
    );

    _scale = TweenSequence<double>([
      TweenSequenceItem(tween: Tween<double>(begin: 1.0, end: 1.25), weight: 50),
      TweenSequenceItem(tween: Tween<double>(begin: 1.25, end: 1.0), weight: 50),
    ]).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeInOut,
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            return Transform.scale(
              scale: _scale.value,
              child: Transform.rotate(
                angle: _rotation.value,
                child: child,
              ),
            );
          },
          child: Text(
            '♠',
            style: TextStyle(
              fontSize: widget.size,
              color: const Color(0xFF991B1B), // Dark blood red spade
              shadows: [
                Shadow(
                  color: Colors.black.withOpacity(0.85),
                  offset: const Offset(1, 2),
                  blurRadius: 4,
                ),
              ],
            ),
          ),
        ),
        if (widget.message.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            widget.message.toUpperCase(),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 12,
              fontWeight: FontWeight.w900,
              letterSpacing: 2,
              shadows: [
                Shadow(
                  color: Colors.black45,
                  blurRadius: 4,
                  offset: Offset(0, 2),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
