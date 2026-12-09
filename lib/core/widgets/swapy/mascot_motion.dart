import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../motion/app_motion.dart';

/// The loop a [MascotMotion] plays. Timings follow the "Mascot · Micro
/// animations" frames in the Figma file.
enum MascotMotionStyle {
  /// A friendly wave: the mascot sways side to side (messages header).
  wave,

  /// Slow breathing for a resting mascot (empty states).
  breathe,

  /// Two small hops, like an idea popping up (add item).
  hop,

  /// Gentle bob with a slight tilt (discover, wardrobe, hero).
  float,

  /// Slides a few pixels back and forth (cart).
  glide,

  /// A light rock, as if riding in the cart.
  rock,

  /// Quick road bumps (delivery van).
  bumps,

  /// A soft double heartbeat (reviews).
  heartbeat,
}

class _Key {
  const _Key(this.t, this.v);

  /// Time in seconds from the start of the loop.
  final double t;
  final double v;
}

class _Loop {
  const _Loop({
    required this.seconds,
    this.dx = const [],
    this.dy = const [],
    this.rotate = const [],
    this.scaleX = const [],
    this.scaleY = const [],
  });

  final double seconds;
  final List<_Key> dx;
  final List<_Key> dy;

  /// Degrees.
  final List<_Key> rotate;
  final List<_Key> scaleX;
  final List<_Key> scaleY;
}

const _heartbeatScale = [
  _Key(0, 1),
  _Key(.25, 1.05),
  _Key(.45, 1),
  _Key(.65, 1.035),
  _Key(.85, 1),
  _Key(1.8, 1),
];

_Loop _loopFor(MascotMotionStyle style) => switch (style) {
  MascotMotionStyle.wave => const _Loop(
    seconds: 2.4,
    rotate: [
      _Key(0, 0),
      _Key(.5, -5),
      _Key(1, 3.5),
      _Key(1.5, -3),
      _Key(2, 1.5),
      _Key(2.4, 0),
    ],
    dy: [_Key(0, 0), _Key(.5, -3), _Key(1, 0), _Key(1.5, -2), _Key(2.4, 0)],
  ),
  MascotMotionStyle.breathe => const _Loop(
    seconds: 3.2,
    scaleY: [_Key(0, 1), _Key(1.6, 1.03), _Key(3.2, 1)],
    scaleX: [_Key(0, 1), _Key(1.6, .99), _Key(3.2, 1)],
    dy: [_Key(0, 0), _Key(1.6, -3), _Key(3.2, 0)],
  ),
  MascotMotionStyle.hop => const _Loop(
    seconds: 2.2,
    dy: [
      _Key(0, 0),
      _Key(.3, -9),
      _Key(.6, 0),
      _Key(.85, -4),
      _Key(1.1, 0),
      _Key(2.2, 0),
    ],
    rotate: [
      _Key(0, 0),
      _Key(.3, 3),
      _Key(.6, -2),
      _Key(.85, 1.5),
      _Key(1.1, 0),
      _Key(2.2, 0),
    ],
  ),
  MascotMotionStyle.float => const _Loop(
    seconds: 2.8,
    dy: [_Key(0, 0), _Key(1.4, -6), _Key(2.8, 0)],
    rotate: [_Key(0, 0), _Key(.7, 1.5), _Key(2.1, -1.5), _Key(2.8, 0)],
  ),
  MascotMotionStyle.glide => const _Loop(
    seconds: 2.6,
    dx: [_Key(0, 0), _Key(1.3, 4), _Key(2.6, 0)],
    rotate: [_Key(0, -1.2), _Key(1.3, 1.2), _Key(2.6, -1.2)],
  ),
  MascotMotionStyle.rock => const _Loop(
    seconds: 1.6,
    dy: [_Key(0, 0), _Key(.4, -3), _Key(.8, 0), _Key(1.2, -2), _Key(1.6, 0)],
    rotate: [
      _Key(0, 0),
      _Key(.4, 1.2),
      _Key(.8, 0),
      _Key(1.2, -1.2),
      _Key(1.6, 0),
    ],
  ),
  MascotMotionStyle.bumps => const _Loop(
    seconds: 1.2,
    dy: [_Key(0, 0), _Key(.3, -3), _Key(.6, 0), _Key(.9, -3), _Key(1.2, 0)],
    rotate: [
      _Key(0, 0),
      _Key(.3, 1.5),
      _Key(.6, 0),
      _Key(.9, -1.5),
      _Key(1.2, 0),
    ],
  ),
  MascotMotionStyle.heartbeat => const _Loop(
    seconds: 1.8,
    scaleX: _heartbeatScale,
    scaleY: _heartbeatScale,
    dy: [_Key(0, 0), _Key(.25, -3), _Key(.85, 0), _Key(1.8, 0)],
  ),
};

/// Value of a keyframe track at [t] seconds, easing between keyframes.
double _sample(List<_Key> keys, double t, double rest) {
  if (keys.isEmpty) return rest;
  if (t <= keys.first.t) return keys.first.v;
  for (var i = 1; i < keys.length; i++) {
    final a = keys[i - 1];
    final b = keys[i];
    if (t <= b.t) {
      final local = (t - a.t) / (b.t - a.t);
      return a.v + (b.v - a.v) * Curves.easeInOut.transform(local);
    }
  }
  return keys.last.v;
}

/// A quiet, continuous micro animation for any mascot picture (SVG or PNG).
///
/// The whole picture moves from its feet, so it works for flat images that
/// cannot be split into layers. Each loop ends with a short rest, and with
/// reduced motion turned on the mascot stays still.
class MascotMotion extends StatefulWidget {
  const MascotMotion({
    super.key,
    required this.child,
    this.style = MascotMotionStyle.float,
    this.delay = Duration.zero,
  });

  final Widget child;
  final MascotMotionStyle style;

  /// Waits before the first loop, so neighbouring mascots do not move in
  /// lockstep.
  final Duration delay;

  @override
  State<MascotMotion> createState() => _MascotMotionState();
}

class _MascotMotionState extends State<MascotMotion>
    with SingleTickerProviderStateMixin {
  static const _rest = Duration(milliseconds: 250);

  late final _controller = AnimationController(
    vsync: this,
    duration: _durationOf(widget.style),
  );
  Timer? _timer;
  bool _started = false;
  bool _reduced = false;

  static Duration _durationOf(MascotMotionStyle style) =>
      Duration(milliseconds: (_loopFor(style).seconds * 1000).round());

  @override
  void initState() {
    super.initState();
    _controller.addStatusListener(_onStatus);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = AppMotion.reduced(context);
    if (_started && reduced == _reduced) return;
    _started = true;
    _reduced = reduced;
    if (reduced) {
      _timer?.cancel();
      _controller
        ..stop()
        ..value = 0;
    } else {
      _schedule(widget.delay);
    }
  }

  @override
  void didUpdateWidget(covariant MascotMotion oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.style != widget.style) {
      _controller.duration = _durationOf(widget.style);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.removeStatusListener(_onStatus);
    _controller.dispose();
    super.dispose();
  }

  void _schedule(Duration wait) {
    _timer?.cancel();
    if (wait == Duration.zero) {
      _controller.forward(from: 0);
      return;
    }
    _timer = Timer(wait, () {
      if (mounted && !_reduced) _controller.forward(from: 0);
    });
  }

  void _onStatus(AnimationStatus status) {
    if (status != AnimationStatus.completed || _reduced) return;
    _schedule(_rest);
  }

  @override
  Widget build(BuildContext context) {
    if (_reduced) return widget.child;
    final loop = _loopFor(widget.style);
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _controller,
        child: widget.child,
        builder: (context, child) {
          final t = _controller.value * loop.seconds;
          return Transform.translate(
            offset: Offset(_sample(loop.dx, t, 0), _sample(loop.dy, t, 0)),
            child: Transform.rotate(
              angle: _sample(loop.rotate, t, 0) * math.pi / 180,
              alignment: Alignment.bottomCenter,
              child: Transform.scale(
                scaleX: _sample(loop.scaleX, t, 1),
                scaleY: _sample(loop.scaleY, t, 1),
                alignment: Alignment.bottomCenter,
                child: child,
              ),
            ),
          );
        },
      ),
    );
  }
}

const _popScale = [
  _Key(0, .55),
  _Key(.45, 1.14),
  _Key(.7, .97),
  _Key(.9, 1),
  _Key(2.4, 1),
];
const _popOpacity = [_Key(0, 0), _Key(.25, 1), _Key(2.4, 1)];
const _popLift = [
  _Key(0, 20),
  _Key(.45, -6),
  _Key(.9, 0),
  _Key(1.2, -16),
  _Key(1.6, 0),
  _Key(1.9, -8),
  _Key(2.2, 0),
  _Key(2.4, 0),
];
const _popTilt = [
  _Key(0, -8),
  _Key(.45, 4),
  _Key(.9, 0),
  _Key(1.2, -4),
  _Key(1.6, 3),
  _Key(2, 0),
  _Key(2.4, 0),
];

const _confettiColors = [
  Color(0xfff4bd53),
  Color(0xffdd5168),
  Color(0xffb5c7a2),
  Color(0xfff4ce87),
  Colors.white,
  Color(0xffdd5168),
  Color(0xfff4bd53),
  Color(0xffb5c7a2),
];

/// A one-off celebration: the mascot pops in, hops twice, and a ring and
/// confetti burst out around it. Afterwards the mascot carries on with the
/// quiet [idle] loop. With reduced motion on, only the mascot is shown.
class MascotCelebration extends StatefulWidget {
  const MascotCelebration({
    super.key,
    required this.child,
    this.size = 300,
    this.idle = MascotMotionStyle.float,
    this.hearts = false,
  });

  final Widget child;

  /// Side of the square the burst is centred in. The mascot sits in the
  /// middle and the confetti flies out from it.
  final double size;
  final MascotMotionStyle idle;

  /// Mixes small hearts into the confetti.
  final bool hearts;

  @override
  State<MascotCelebration> createState() => _MascotCelebrationState();
}

class _MascotCelebrationState extends State<MascotCelebration>
    with SingleTickerProviderStateMixin {
  static const _length = 2.4;

  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );
  bool _started = false;
  bool _reduced = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = AppMotion.reduced(context);
    if (_started && reduced == _reduced) return;
    _started = true;
    _reduced = reduced;
    if (reduced) {
      _controller.value = 1;
    } else {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_reduced) {
      return SizedBox(
        width: widget.size,
        height: widget.size,
        child: Center(child: widget.child),
      );
    }
    final mascot = MascotMotion(
      style: widget.idle,
      delay: const Duration(milliseconds: 2400),
      child: widget.child,
    );
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: _controller,
        child: mascot,
        builder: (context, child) {
          final t = _controller.value * _length;
          return Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _BurstPainter(seconds: t, hearts: widget.hearts),
                  ),
                ),
              ),
              Opacity(
                opacity: _sample(_popOpacity, t, 1).clamp(0.0, 1.0),
                child: Transform.translate(
                  offset: Offset(0, _sample(_popLift, t, 0)),
                  child: Transform.rotate(
                    angle: _sample(_popTilt, t, 0) * math.pi / 180,
                    child: Transform.scale(
                      scale: _sample(_popScale, t, 1),
                      child: child,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _BurstPainter extends CustomPainter {
  const _BurstPainter({required this.seconds, required this.hearts});

  final double seconds;
  final bool hearts;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final t = seconds;

    // Ring that expands and fades.
    if (t < .9) {
      final p = Curves.easeOut.transform(t / .9);
      canvas.drawCircle(
        center,
        size.width / 2 * (.7 + .65 * p),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = const Color(0xffefb646).withValues(alpha: .9 * (1 - p)),
      );
    }

    for (var i = 0; i < 8; i++) {
      final start = .25 + i * .05;
      final local = t - start;
      if (local < 0) continue;
      final angle = i / 8 * math.pi * 2 + .3;
      final reach = size.width * (.42 + .06 * (i % 3));
      final out = Curves.easeOut.transform((local / .9).clamp(0.0, 1.0));
      final drift = ((t - (start + .9)) / (2.4 - (start + .9))).clamp(0.0, 1.0);
      final position =
          center +
          Offset(
            math.cos(angle) * reach * (out + .08 * drift),
            math.sin(angle) * reach * out - 10 * out + 40 * drift,
          );
      final fadeIn = (local / .15).clamp(0.0, 1.0);
      final fadeOut =
          1 - ((t - (start + .9)) / (2.2 - (start + .9))).clamp(0.0, 1.0);
      final opacity = fadeIn * fadeOut;
      if (opacity <= 0) continue;
      final scale = local < .2
          ? 0.3 + (1.2 - .3) * (local / .2)
          : 1.2 - .4 * ((t - (start + .2)) / (2.4 - (start + .2)));
      final paint = Paint()
        ..color = _confettiColors[i].withValues(alpha: opacity);
      final unit = 5.0 + (i % 3) * 1.5;
      canvas
        ..save()
        ..translate(position.dx, position.dy)
        ..rotate((i.isOdd ? 1 : -1) * 2.1 * t / 2.4);
      if (hearts && i.isOdd) {
        canvas.drawPath(_heart(unit * 1.5 * scale), paint);
      } else {
        canvas.drawCircle(Offset.zero, unit * scale, paint);
      }
      canvas.restore();
    }
  }

  static Path _heart(double s) => Path()
    ..moveTo(0, s * .45)
    ..cubicTo(-s * 1.1, -s * .2, -s * .5, -s * .9, 0, -s * .35)
    ..cubicTo(s * .5, -s * .9, s * 1.1, -s * .2, 0, s * .45)
    ..close();

  @override
  bool shouldRepaint(covariant _BurstPainter oldDelegate) =>
      oldDelegate.seconds != seconds || oldDelegate.hearts != hearts;
}
