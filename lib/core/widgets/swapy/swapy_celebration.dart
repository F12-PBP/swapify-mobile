import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../motion/app_motion.dart';
import '../../theme/app_theme.dart';
import 'swapy_parts.dart';

/// Swapy celebrating on the "All Set" screen, built from the layered
/// "Swapy Rig / Celebrate" frame in Figma.
///
/// Sequence: entrance pop (0.6s) → three celebration jumps (2.4s) → gentle
/// idle loop with blinking (~19s), then Swapy rests and keeps blinking.
/// Confetti bursts on the entrance and on the second jump. Tapping Swapy while
/// idle plays a small hop with a mini burst. With reduced motion turned on,
/// Swapy is shown in the resting pose without confetti.
class SwapyCelebration extends StatefulWidget {
  const SwapyCelebration({
    super.key,
    this.width = 272,
    this.showBackdrop = true,
    this.onDark = false,
  });

  /// Rendered width; the height follows the rig's 400×440 canvas.
  final double width;

  /// Draws the glow and rotating dashed ring behind Swapy. Turn off when the
  /// screen already provides its own backdrop (e.g. `MascotBackdrop`).
  final bool showBackdrop;

  /// Uses a confetti palette that stays visible on the dark red brand colour.
  final bool onDark;

  @override
  State<SwapyCelebration> createState() => _SwapyCelebrationState();
}

enum _Phase { entrance, celebrate, idle }

class _SwapyCelebrationState extends State<SwapyCelebration>
    with TickerProviderStateMixin {
  static const _idleLoops = 8;
  static const _idleLoop = Duration(milliseconds: 2400);

  /// Seconds the full confetti timeline takes, stagger included.
  static const _burstSeconds = 1.9;

  /// Ring turns over the whole idle stretch: one turn every 12s.
  static const _ringTurns = 2400 * _idleLoops / 12000;

  late final _entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  );
  late final _celebrate = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  );
  late final _ambient = AnimationController(
    vsync: this,
    duration: _idleLoop * _idleLoops,
  );
  late final _burst = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1900),
  );
  late final _hop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
  );
  late final _blink = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 160),
  );
  late final Listenable _ticks = Listenable.merge([
    _entrance,
    _celebrate,
    _ambient,
    _burst,
    _hop,
    _blink,
  ]);

  final _random = math.Random();
  Timer? _blinkTimer;
  _Phase _phase = _Phase.entrance;
  int _burstPieces = _confetti.length;
  bool _secondBurstFired = false;
  bool _started = false;
  bool _reduced = false;

  static Widget _layer(String svg) => SvgPicture.string(
    svg,
    width: SwapyParts.canvas.width,
    height: SwapyParts.canvas.height,
    excludeFromSemantics: true,
  );

  // Built once and reused every frame; only their transforms change.
  final _shadow = _layer(SwapyParts.shadow);
  final _armLeft = _layer(SwapyParts.armLeft);
  final _armRight = _layer(SwapyParts.armRight);
  final _tail = _layer(SwapyParts.tail);
  final _body = _layer(SwapyParts.body);
  final _head = _layer(SwapyParts.head);
  final _eyesHappy = _layer(SwapyParts.eyesHappy);
  final _eyesOpen = _layer(SwapyParts.eyesOpen);
  final _scarfBand = _layer(SwapyParts.scarfBand);
  final _scarfTail = _layer(SwapyParts.scarfTail);
  final _partyHat = _layer(SwapyParts.partyHat);
  final _starLeft = _layer(SwapyParts.starLeft);
  final _starRight = _layer(SwapyParts.starRight);
  final _burstLines = _layer(SwapyParts.burstLines);

  @override
  void initState() {
    super.initState();
    _celebrate.addListener(_onCelebrateTick);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = AppMotion.reduced(context);
    if (_started && reduced == _reduced) return;
    _started = true;
    _reduced = reduced;
    if (reduced) {
      _showResting();
    } else {
      _play();
    }
  }

  @override
  void dispose() {
    _blinkTimer?.cancel();
    _celebrate.removeListener(_onCelebrateTick);
    _entrance.dispose();
    _celebrate.dispose();
    _ambient.dispose();
    _burst.dispose();
    _hop.dispose();
    _blink.dispose();
    super.dispose();
  }

  Future<void> _play() async {
    _blinkTimer?.cancel();
    _phase = _Phase.entrance;
    _celebrate.value = 0;
    _ambient.value = 0;
    _hop.value = 0;
    _blink.value = 0;
    _secondBurstFired = false;
    _fireBurst(_confetti.length);
    try {
      await _entrance.forward(from: 0).orCancel;
      if (!mounted) return;
      setState(() => _phase = _Phase.celebrate);
      await _celebrate.forward(from: 0).orCancel;
      if (!mounted) return;
      setState(() => _phase = _Phase.idle);
      _scheduleBlink();
      await _ambient.forward(from: 0).orCancel;
    } on TickerCanceled {
      // Interrupted by a tap, reduced motion or dispose.
    }
  }

  void _showResting() {
    _blinkTimer?.cancel();
    for (final controller in [
      _entrance,
      _celebrate,
      _ambient,
      _burst,
      _hop,
      _blink,
    ]) {
      controller.stop();
    }
    _entrance.value = 1;
    _celebrate.value = 1;
    _ambient.value = 1;
    _burst.value = 0;
    _hop.value = 0;
    _blink.value = 0;
    _phase = _Phase.idle;
  }

  void _onCelebrateTick() {
    // Second confetti burst at the peak of the second jump.
    if (_reduced || _secondBurstFired || _celebrate.value < .5) return;
    _secondBurstFired = true;
    _fireBurst(_confetti.length);
  }

  void _fireBurst(int pieces) {
    _burstPieces = pieces;
    _burst.forward(from: 0);
  }

  void _scheduleBlink() {
    _blinkTimer?.cancel();
    _blinkTimer = Timer(
      Duration(milliseconds: 2000 + _random.nextInt(3000)),
      () {
        if (!mounted || _reduced) return;
        _blink.forward(from: 0);
        _scheduleBlink();
      },
    );
  }

  void _onTap() {
    if (_reduced || _phase != _Phase.idle) return;
    HapticFeedback.selectionClick();
    _hop.forward(from: 0);
    _fireBurst(6);
    _ambient.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final canvas = SwapyParts.canvas;
    return Semantics(
      label: 'Swapy celebrating',
      image: true,
      child: GestureDetector(
        onTap: _onTap,
        behavior: HitTestBehavior.opaque,
        child: RepaintBoundary(
          child: SizedBox(
            width: widget.width,
            height: widget.width * canvas.height / canvas.width,
            child: FittedBox(
              child: SizedBox.fromSize(
                size: canvas,
                child: AnimatedBuilder(
                  animation: _ticks,
                  builder: (context, _) => _scene(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _scene() {
    final e = _entrance.value;
    final a = _ambient.value;

    // Entrance: pop up from +40px with squash → stretch → settle.
    var lift = 40 * (1 - Curves.easeOutBack.transform(e));
    double sx;
    double sy;
    if (e < .5) {
      final k = Curves.easeOut.transform(e / .5);
      sx = _lerp(1.1, .95, k);
      sy = _lerp(.86, 1.05, k);
    } else {
      final k = Curves.easeInOut.transform((e - .5) / .5);
      sx = _lerp(.95, 1, k);
      sy = _lerp(1.05, 1, k);
    }
    final appear = (e / .25).clamp(0.0, 1.0);

    // Celebrate: three jumps, arms waving, stretch in the air.
    final p = (_celebrate.value * 3) % 1;
    final jump = math.sin(math.pi * p);
    final wave = math.sin(2 * math.pi * p);
    lift -= 24 * jump;
    sx *= 1 - .03 * jump;
    sy *= 1 + .05 * jump;

    // Tap: a quick hop.
    final hop = math.sin(math.pi * _hop.value);
    lift -= 16 * hop;

    // Idle: breathe, head tilt, hat wobble, tail sway.
    final t = 2 * math.pi * ((a * _idleLoops) % 1);
    sy *= 1 + .01 * (1 - math.cos(t));

    final hatIn = Curves.easeOutBack.transform(
      ((e - .15) / .85).clamp(0.0, 1.0),
    );
    final hatShift = -46 * (1 - hatIn);
    final hatAngle =
        _deg(-8) * (1 - hatIn) + _deg(6) * wave - _deg(4) * math.sin(t);
    final headAngle = _deg(4) * wave + _deg(3) * math.sin(t);
    final armLeftAngle = _deg(18) * wave + _deg(4) * math.sin(t);
    final armRightAngle = -_deg(18) * wave - _deg(4) * math.sin(t);
    final tailAngle = _deg(10) * wave + _deg(8) * math.sin(t);
    final scarfAngle =
        _deg(12) * jump * math.sin(2 * math.pi * p - .8) +
        _deg(6) * math.sin(t);

    // Party FX.
    final ringIn = Curves.easeOut.transform((e / .58).clamp(0.0, 1.0));
    final breath = (1 - math.cos(t)) / 2;
    final burstTime = _burst.isAnimating ? _burst.value * _burstSeconds : null;
    var starScale = 1.0;
    if (burstTime != null &&
        _burstPieces == _confetti.length &&
        burstTime < .45) {
      final k = ((burstTime - .1) / .35).clamp(0.0, 1.0);
      starScale = .25 + .75 * Curves.easeOutBack.transform(k);
    }
    final twinkleEnvelope = math.min(
      1.0,
      math.min(a * _idleLoops, (1 - a) * _idleLoops),
    );
    final twinkle = 2 * math.pi * ((a * _idleLoops * 2) % 1);
    final twinkleLeft = twinkleEnvelope * math.sin(twinkle);
    final twinkleRight = twinkleEnvelope * math.sin(twinkle + math.pi);

    var burstLinesOpacity = 0.0;
    var burstLinesScale = 1.0;
    if (burstTime != null) {
      if (burstTime >= .05 && burstTime < .35) {
        burstLinesOpacity = (burstTime - .05) / .3;
      } else if (burstTime >= .35 && burstTime < .6) {
        burstLinesOpacity = 1 - (burstTime - .35) / .25;
      }
      burstLinesScale = .85 + .25 * ((burstTime - .05) / .55).clamp(0.0, 1.0);
    }

    final showHappyEyes = _phase != _Phase.idle || _hop.isAnimating;
    // Blink: squash the open eyes shut and back open.
    final eyeOpenness = _blink.isAnimating
        ? 1 - .9 * math.sin(math.pi * _blink.value)
        : 1.0;
    final eyes = showHappyEyes
        ? Positioned.fill(child: _eyesHappy)
        : _part(
            _eyesOpen,
            pivot: const Offset(206, SwapyParts.eyeCenterY),
            scaleY: eyeOpenness,
          );

    return Stack(
      clipBehavior: Clip.none,
      children: [
        if (widget.showBackdrop)
          Positioned.fill(
            child: CustomPaint(
              painter: _BackFxPainter(
                ringScale: (.6 + .4 * ringIn) * (1 + .03 * breath),
                ringOpacity: ringIn,
                ringAngle: 2 * math.pi * a * _ringTurns,
                glowOpacity: ringIn * (.4 + .2 * breath),
              ),
            ),
          ),
        _part(
          _shadow,
          pivot: const Offset(206, 392),
          scaleX: (.6 + .4 * appear) * (1 - .25 * jump - .2 * hop),
          scaleY: (.6 + .4 * appear) * (1 - .25 * jump - .2 * hop),
          opacity: appear,
        ),
        _part(
          Stack(
            clipBehavior: Clip.none,
            children: [
              _part(
                _armLeft,
                pivot: const Offset(122, 270),
                angle: armLeftAngle,
              ),
              _part(
                _armRight,
                pivot: const Offset(290, 268),
                angle: armRightAngle,
              ),
              _part(_tail, pivot: const Offset(266, 340), angle: tailAngle),
              Positioned.fill(child: _body),
              _part(
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(child: _head),
                    eyes,
                    _part(
                      _partyHat,
                      pivot: const Offset(205, 120),
                      angle: hatAngle,
                      shift: Offset(0, hatShift),
                    ),
                  ],
                ),
                pivot: const Offset(206, 250),
                angle: headAngle,
              ),
              Positioned.fill(child: _scarfBand),
              _part(
                _scarfTail,
                pivot: const Offset(143, 247),
                angle: scarfAngle,
              ),
            ],
          ),
          pivot: const Offset(206, 370),
          scaleX: sx,
          scaleY: sy,
          shift: Offset(0, lift),
          opacity: appear,
        ),
        _part(
          _burstLines,
          pivot: const Offset(206, 250),
          scaleX: burstLinesScale,
          scaleY: burstLinesScale,
          opacity: burstLinesOpacity,
        ),
        _part(
          _starLeft,
          pivot: const Offset(83, 123),
          angle: _deg(10) * twinkleLeft,
          scaleX:
              starScale *
              (1 - .075 * (1 - math.cos(twinkle)) * twinkleEnvelope),
          scaleY:
              starScale *
              (1 - .075 * (1 - math.cos(twinkle)) * twinkleEnvelope),
          opacity: appear,
        ),
        _part(
          _starRight,
          pivot: const Offset(326, 108),
          angle: _deg(10) * twinkleRight,
          scaleX:
              starScale *
              (1 - .075 * (1 + math.cos(twinkle)) * twinkleEnvelope),
          scaleY:
              starScale *
              (1 - .075 * (1 + math.cos(twinkle)) * twinkleEnvelope),
          opacity: appear,
        ),
        Positioned.fill(
          child: CustomPaint(
            painter: _FrontFxPainter(
              colors: widget.onDark ? _confettiColorsOnDark : _confettiColors,
              burstTime: burstTime,
              burstPieces: _burstPieces,
              sparklePhase: (a * _idleLoops) % 1,
            ),
          ),
        ),
      ],
    );
  }

  /// Places a full-canvas layer and transforms it around [pivot]
  /// (rig coordinates): point → pivot + shift + R·S·(point − pivot).
  static Widget _part(
    Widget child, {
    required Offset pivot,
    double angle = 0,
    double scaleX = 1,
    double scaleY = 1,
    Offset shift = Offset.zero,
    double opacity = 1,
  }) {
    final visible = opacity.clamp(0.0, 1.0);
    Widget layer = Transform(
      origin: pivot,
      transform: Matrix4.identity()
        ..translateByDouble(shift.dx, shift.dy, 0, 1)
        ..rotateZ(angle)
        ..scaleByDouble(scaleX, scaleY, 1, 1),
      child: child,
    );
    if (visible < 1) layer = Opacity(opacity: visible, child: layer);
    return Positioned.fill(child: layer);
  }
}

double _deg(double degrees) => degrees * math.pi / 180;

double _lerp(double a, double b, double t) => a + (b - a) * t;

const _burstOrigin = Offset(206, 240);

/// Confetti pieces: x, y, shape (0 strip, 1 dot, 2 triangle), rotation (deg).
/// Positions match the Confetti 01–16 layers in the Figma rig.
const _confetti = <(double, double, int, double)>[
  (58.0, 170.0, 0, 20.0),
  (100.0, 58.0, 1, 0.0),
  (168.0, 34.0, 0, -35.0),
  (250.0, 40.0, 2, 15.0),
  (334.0, 58.0, 0, 40.0),
  (362.0, 168.0, 1, 0.0),
  (34.0, 262.0, 2, -20.0),
  (374.0, 262.0, 0, -60.0),
  (78.0, 352.0, 1, 0.0),
  (342.0, 346.0, 0, 25.0),
  (136.0, 96.0, 2, 30.0),
  (284.0, 98.0, 1, 0.0),
  (28.0, 92.0, 0, 70.0),
  (386.0, 112.0, 2, -10.0),
  (116.0, 404.0, 0, -45.0),
  (300.0, 408.0, 2, 50.0),
];

const _confettiColors = <Color>[
  SwapifyColors.primary,
  Color(0xFFE49A00),
  Color(0xFF227D51),
  SwapifyColors.secondary,
  Color(0xFFDE535E),
  Color(0xFFEFB646),
];

/// Same palette with the dark red swapped for cream, for dark backgrounds.
const _confettiColorsOnDark = <Color>[
  SwapifyColors.primaryLight,
  Color(0xFFE49A00),
  Color(0xFF227D51),
  SwapifyColors.secondary,
  Color(0xFFDE535E),
  Color(0xFFEFB646),
];

/// Sparkles: x, y, colour, size. Matches Sparkle 1–5 in the Figma rig.
const _sparkles = <(double, double, Color, double)>[
  (48.0, 214.0, Color(0xFFE49A00), 18.0),
  (362.0, 212.0, SwapifyColors.secondary, 16.0),
  (206.0, 26.0, Color(0xFFE49A00), 20.0),
  (44.0, 402.0, Color(0xFFDE535E), 14.0),
  (366.0, 394.0, Color(0xFF227D51), 15.0),
];

/// Soft glow and the rotating dashed ring behind Swapy.
class _BackFxPainter extends CustomPainter {
  _BackFxPainter({
    required this.ringScale,
    required this.ringOpacity,
    required this.ringAngle,
    required this.glowOpacity,
  });

  final double ringScale;
  final double ringOpacity;
  final double ringAngle;
  final double glowOpacity;

  static const _center = Offset(206, 262);
  static const _glowColor = Color(0xFFF4CE87);
  static const _ringColor = Color(0xFFEA999E);
  static const _dashes = 44;

  @override
  void paint(Canvas canvas, Size size) {
    if (glowOpacity > 0) {
      canvas.drawCircle(
        _center,
        135,
        Paint()..color = _glowColor.withValues(alpha: glowOpacity),
      );
    }
    if (ringOpacity <= 0) return;
    final paint = Paint()
      ..color = _ringColor.withValues(alpha: ringOpacity.clamp(0.0, 1.0))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final rect = Rect.fromCircle(center: _center, radius: 155 * ringScale);
    const step = 2 * math.pi / _dashes;
    for (var i = 0; i < _dashes; i++) {
      canvas.drawArc(rect, ringAngle + i * step, step * 10 / 22, false, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _BackFxPainter old) =>
      old.ringScale != ringScale ||
      old.ringOpacity != ringOpacity ||
      old.ringAngle != ringAngle ||
      old.glowOpacity != glowOpacity;
}

/// Confetti burst and twinkling sparkles in front of Swapy.
class _FrontFxPainter extends CustomPainter {
  _FrontFxPainter({
    required this.colors,
    required this.burstTime,
    required this.burstPieces,
    required this.sparklePhase,
  });

  final List<Color> colors;

  /// Seconds since the burst started, or null when no burst is playing.
  final double? burstTime;
  final int burstPieces;

  /// Position in the current 2.4s idle loop (0–1).
  final double sparklePhase;

  static final _triangle = Path()
    ..moveTo(0, -6)
    ..lineTo(6.5, 6)
    ..lineTo(-6.5, 6)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    _paintConfetti(canvas);
    _paintSparkles(canvas);
  }

  void _paintConfetti(Canvas canvas) {
    final time = burstTime;
    if (time == null) return;
    for (var i = 0; i < burstPieces; i++) {
      final (x, y, shape, rotation) = _confetti[i];
      final t = time - .02 * i;
      if (t < 0) continue;
      Offset position;
      double scale;
      double angle;
      var opacity = 1.0;
      if (t < .35) {
        // Fly out from behind Swapy's head.
        final u = Curves.easeOutCubic.transform(t / .35);
        position = Offset.lerp(_burstOrigin, Offset(x, y), u)!;
        scale = .45 + .55 * u;
        angle = rotation * u;
      } else {
        // Drift down with a little sway, spin, then fade.
        final v = ((t - .35) / 1.25).clamp(0.0, 1.0);
        final sway = 8 * math.sin(v * 2 * math.pi) * (i.isEven ? 1 : -1);
        position = Offset(x + sway, y + 120 * Curves.easeIn.transform(v));
        scale = 1;
        angle = rotation + 200 * v;
        if (t > 1.3) opacity = (1 - (t - 1.3) / .3).clamp(0.0, 1.0);
      }
      if (opacity <= 0) continue;
      final paint = Paint()
        ..color = colors[i % colors.length].withValues(alpha: opacity);
      canvas
        ..save()
        ..translate(position.dx, position.dy)
        ..rotate(_deg(angle))
        ..scale(scale);
      switch (shape) {
        case 0:
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(center: Offset.zero, width: 8, height: 16),
              const Radius.circular(2),
            ),
            paint,
          );
        case 1:
          canvas.drawCircle(Offset.zero, 5.5, paint);
        default:
          canvas.drawPath(_triangle, paint);
      }
      canvas.restore();
    }
  }

  void _paintSparkles(Canvas canvas) {
    for (var k = 0; k < _sparkles.length; k++) {
      // Each sparkle twinkles for a quarter of the loop, one after another.
      final q = (sparklePhase - .1 - .12 * k) % 1;
      if (q >= .25) continue;
      final w = q / .25;
      final (x, y, color, size) = _sparkles[k];
      final paint = Paint()
        ..color = color.withValues(alpha: math.sin(math.pi * w));
      canvas.drawPath(
        _sparklePath(Offset(x, y), size / 2 * (.6 + .6 * w)),
        paint,
      );
    }
  }

  static Path _sparklePath(Offset center, double radius) {
    final path = Path();
    for (var i = 0; i < 8; i++) {
      final r = i.isEven ? radius : radius * .32;
      final a = -math.pi / 2 + i * math.pi / 4;
      final point = center + Offset(math.cos(a) * r, math.sin(a) * r);
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    return path..close();
  }

  @override
  bool shouldRepaint(covariant _FrontFxPainter old) =>
      old.colors != colors ||
      old.burstTime != burstTime ||
      old.burstPieces != burstPieces ||
      old.sparklePhase != sparklePhase;
}
