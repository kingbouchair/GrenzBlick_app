import 'dart:async';
import 'package:flutter/material.dart';

class GrenziAnimatedMascot extends StatefulWidget {
  const GrenziAnimatedMascot({
    super.key,
    required this.baseAsset,
    this.altFrameAsset,
    this.height = 174,
    this.altInterval = const Duration(milliseconds: 3400),
    this.altDuration = const Duration(milliseconds: 220),
    this.enableBreathing = true,
  });

  final String baseAsset;
  final String? altFrameAsset;
  final double height;
  final Duration altInterval;
  final Duration altDuration;
  final bool enableBreathing;

  @override
  State<GrenziAnimatedMascot> createState() => _GrenziAnimatedMascotState();
}

class _GrenziAnimatedMascotState extends State<GrenziAnimatedMascot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _breathController;
  Timer? _blinkTimer;
  Timer? _resetTimer;
  bool _showAltFrame = false;

  @override
  void initState() {
    super.initState();
    _breathController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    );
    if (widget.enableBreathing) {
      _breathController.repeat(reverse: true);
    }
    _scheduleBlink();
  }

  void _scheduleBlink() {
    if (widget.altFrameAsset == null) return;
    _blinkTimer = Timer.periodic(widget.altInterval, (_) {
      if (!mounted) return;
      setState(() => _showAltFrame = true);
      _resetTimer?.cancel();
      _resetTimer = Timer(widget.altDuration, () {
        if (!mounted) return;
        setState(() => _showAltFrame = false);
      });
    });
  }

  @override
  void dispose() {
    _blinkTimer?.cancel();
    _resetTimer?.cancel();
    _breathController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Widget mascotStack = widget.altFrameAsset == null
        ? Image.asset(
            widget.baseAsset,
            height: widget.height,
            fit: BoxFit.contain,
            alignment: Alignment.bottomCenter,
          )
        : IndexedStack(
            index: _showAltFrame ? 1 : 0,
            alignment: Alignment.bottomCenter,
            children: [
              Image.asset(
                widget.baseAsset,
                height: widget.height,
                fit: BoxFit.contain,
                alignment: Alignment.bottomCenter,
              ),
              Image.asset(
                widget.altFrameAsset!,
                height: widget.height,
                fit: BoxFit.contain,
                alignment: Alignment.bottomCenter,
              ),
            ],
          );

    if (!widget.enableBreathing) return mascotStack;

    return AnimatedBuilder(
      animation: _breathController,
      builder: (context, child) {
        final double t = Curves.easeInOut.transform(_breathController.value);
        return Transform.translate(
          offset: Offset(0, -2.5 * t),
          child: Transform.scale(
            scaleY: 1.0 + (0.015 * t),
            scaleX: 1.0 - (0.006 * t),
            alignment: Alignment.bottomCenter,
            child: child,
          ),
        );
      },
      child: mascotStack,
    );
  }
}
