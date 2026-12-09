import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../motion/app_motion.dart';
import 'swapy_poses.dart';

/// How Swapy moves in a [SwapyMotion] loop.
enum SwapyMotionStyle {
  /// Hops up and lands with a little squash (welcome screen).
  bounce,

  /// Floats and breathes gently (auth and set-up headers).
  float,

  /// Small road bumps with a slight rock (riding the van).
  drive,
}

/// A quiet, continuous micro animation for an onboarding mascot.
///
/// The pose is drawn as separate shadow, body and eye layers so the shadow
/// stays on the ground while Swapy moves, and the open eyes can blink every
/// few seconds. Each loop ends with a short rest at the neutral pose. With
/// reduced motion turned on, Swapy stays still.
class SwapyMotion extends StatefulWidget {
  const SwapyMotion({
    super.key,
    required this.pose,
    required this.width,
    required this.height,
    this.style = SwapyMotionStyle.float,
    this.mascotKey,
    this.backdropBuilder,
  });

  final SwapyPose pose;
  final double width;
  final double height;
  final SwapyMotionStyle style;

  /// Key for the moving body layer, e.g. to follow Swapy in tests.
  final Key? mascotKey;

  /// Builds a backdrop around Swapy that moves in step with the loop.
  ///
  /// [phase] runs 0→1 over each loop (0 during the rest) and [loop] counts
  /// finished loops, so slow drifts can carry on from one loop to the next.
  /// Sharing Swapy's loop keeps the backdrop resting whenever Swapy rests.
  final Widget Function(
    BuildContext context,
    double phase,
    int loop,
    Widget mascot,
  )?
  backdropBuilder;

  @override
  State<SwapyMotion> createState() => _SwapyMotionState();
}

class _SwapyMotionState extends State<SwapyMotion>
    with TickerProviderStateMixin {
  static const _rest = Duration(milliseconds: 250);

  late final _cycle = AnimationController(
    vsync: this,
    duration: _cycleDuration(widget.style),
  );
  late final _blink = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 160),
  );
  late final Listenable _ticks = Listenable.merge([_cycle, _blink]);

  final _random = math.Random();
  Timer? _restTimer;
  Timer? _blinkTimer;
  bool _started = false;
  bool _reduced = false;
  int _loop = 0;

  static Duration _cycleDuration(SwapyMotionStyle style) => switch (style) {
    SwapyMotionStyle.bounce => const Duration(milliseconds: 1600),
    SwapyMotionStyle.float => const Duration(milliseconds: 2800),
    SwapyMotionStyle.drive => const Duration(milliseconds: 1200),
  };

  @override
  void initState() {
    super.initState();
    _cycle.addStatusListener(_onCycleStatus);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = AppMotion.reduced(context);
    if (_started && reduced == _reduced) return;
    _started = true;
    _reduced = reduced;
    if (reduced) {
      _stop();
    } else {
      _cycle.forward(from: 0);
      _scheduleBlink();
    }
  }

  @override
  void didUpdateWidget(covariant SwapyMotion oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.style != widget.style) {
      _cycle.duration = _cycleDuration(widget.style);
    }
    if (oldWidget.pose.eyes == null && widget.pose.eyes != null) {
      _scheduleBlink();
    }
  }

  @override
  void dispose() {
    _restTimer?.cancel();
    _blinkTimer?.cancel();
    _cycle.removeStatusListener(_onCycleStatus);
    _cycle.dispose();
    _blink.dispose();
    super.dispose();
  }

  void _stop() {
    _restTimer?.cancel();
    _blinkTimer?.cancel();
    _loop = 0;
    _cycle
      ..stop()
      ..value = 0;
    _blink
      ..stop()
      ..value = 0;
  }

  void _onCycleStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || _reduced) return;
    _loop++;
    // A short rest between loops keeps the motion calm.
    _restTimer?.cancel();
    _restTimer = Timer(_rest, () {
      if (mounted && !_reduced) _cycle.forward(from: 0);
    });
  }

  void _scheduleBlink() {
    _blinkTimer?.cancel();
    if (_reduced || widget.pose.eyes == null) return;
    _blinkTimer = Timer(
      Duration(milliseconds: 2500 + _random.nextInt(3000)),
      () {
        if (!mounted || _reduced) return;
        _blink.forward(from: 0);
        _scheduleBlink();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final pose = widget.pose;
    final size = Size(widget.width, widget.height);
    // Layers use BoxFit.contain like SvgPicture, so map viewBox → widget.
    final scale = math.min(
      size.width / pose.size.width,
      size.height / pose.size.height,
    );
    final inset = Offset(
      (size.width - pose.size.width * scale) / 2,
      (size.height - pose.size.height * scale) / 2,
    );
    Offset toWidget(Offset point) => inset + point * scale;

    Widget layer(String svg, {Key? key}) => SvgPicture.string(
      svg,
      key: key,
      width: size.width,
      height: size.height,
      excludeFromSemantics: true,
    );

    final shadow = layer(pose.shadow);
    final body = layer(pose.body, key: widget.mascotKey);
    final eyes = pose.eyes == null ? null : layer(pose.eyes!);
    final ground = toWidget(pose.ground);
    final eyePivot = toWidget(pose.eyeCenter);
    final height = pose.size.height * scale;

    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _ticks,
        builder: (context, _) {
          final m = _MotionFrame.of(widget.style, _cycle.value, height);
          final openness = _blink.isAnimating
              ? 1 - .9 * math.sin(math.pi * _blink.value)
              : 1.0;
          final mascot = SizedBox.fromSize(
            size: size,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: Opacity(
                    opacity: m.shadowOpacity,
                    child: Transform(
                      origin: ground,
                      transform: Matrix4.diagonal3Values(
                        m.shadowScale,
                        m.shadowScale,
                        1,
                      ),
                      child: shadow,
                    ),
                  ),
                ),
                Positioned.fill(
                  child: Transform(
                    origin: ground,
                    transform: Matrix4.identity()
                      ..translateByDouble(0, m.lift, 0, 1)
                      ..rotateZ(m.angle)
                      ..scaleByDouble(m.scaleX, m.scaleY, 1, 1),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned.fill(child: body),
                        if (eyes != null)
                          Positioned.fill(
                            child: Transform(
                              origin: eyePivot,
                              transform: Matrix4.diagonal3Values(
                                1,
                                openness,
                                1,
                              ),
                              child: eyes,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
          final backdrop = widget.backdropBuilder;
          return backdrop == null
              ? mascot
              : backdrop(context, _cycle.value, _loop, mascot);
        },
      ),
    );
  }
}

/// Body and shadow transform for one moment of a loop.
class _MotionFrame {
  const _MotionFrame({
    this.lift = 0,
    this.angle = 0,
    this.scaleX = 1,
    this.scaleY = 1,
    this.shadowScale = 1,
    this.shadowOpacity = 1,
  });

  /// Vertical offset in pixels (negative is up).
  final double lift;
  final double angle;
  final double scaleX;
  final double scaleY;
  final double shadowScale;
  final double shadowOpacity;

  /// [t] runs 0→1 over one loop; every style is neutral at 0 and 1.
  /// [height] is the artwork's rendered height, so motion scales with size.
  static _MotionFrame of(SwapyMotionStyle style, double t, double height) {
    switch (style) {
      case SwapyMotionStyle.bounce:
        final double hop;
        if (t < .38) {
          hop = Curves.easeOutCubic.transform(t / .38);
        } else if (t < .70) {
          hop = 1 - Curves.easeInCubic.transform((t - .38) / .32);
        } else {
          hop = 0;
        }
        final stretch = t < .70 ? math.sin(math.pi * t / .70) : 0.0;
        final squash = t >= .70 && t < .88
            ? 1 - ((t - .77).abs() / .11).clamp(0.0, 1.0)
            : 0.0;
        return _MotionFrame(
          lift: -hop * height * .064,
          scaleX: 1 - .025 * stretch + .045 * squash,
          scaleY: 1 + .035 * stretch - .06 * squash,
          shadowScale: 1 - .3 * hop,
          shadowOpacity: 1 - .45 * hop,
        );
      case SwapyMotionStyle.float:
        final rise = (1 - math.cos(2 * math.pi * t)) / 2;
        return _MotionFrame(
          lift: -rise * height * .035,
          angle: 2 * math.pi / 180 * math.sin(2 * math.pi * t),
          scaleX: 1 - .01 * rise,
          scaleY: 1 + .02 * rise,
          shadowScale: 1 - .12 * rise,
        );
      case SwapyMotionStyle.drive:
        final bump = math.sin(2 * math.pi * t).abs();
        return _MotionFrame(
          lift: -bump * height * .02,
          angle: 1.5 * math.pi / 180 * math.sin(2 * math.pi * t),
          scaleY: 1 - .015 * bump,
          shadowScale: 1 - .06 * bump,
        );
    }
  }
}
