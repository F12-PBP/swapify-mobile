import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

/// Shared timings for short, functional transitions.
abstract final class AppMotion {
  static const quick = Duration(milliseconds: 140);
  static const transition = Duration(milliseconds: 220);
  static const curve = Curves.easeOutCubic;

  /// Softer, longer movement for onboarding steps.
  static const page = Duration(milliseconds: 520);
  static const pageCurve = Curves.easeInOutCubic;

  /// Whole-screen switches, where a sheet rises like a drawer.
  static const sheet = Duration(milliseconds: 560);

  /// Decelerating entry, like a drawer settling into place.
  static const enter = Cubic(.2, 0, 0, 1);

  /// Accelerating exit (applied in time, not reversed).
  static const exit = Cubic(.3, 0, .8, .15);

  static bool reduced(BuildContext context) =>
      (MediaQuery.maybeOf(context)?.disableAnimations ?? false) ||
      (_MotionScope.maybeOf(context) ??
          WidgetsBinding
              .instance
              .platformDispatcher
              .accessibilityFeatures
              .reduceMotion);

  static Duration duration(BuildContext context, Duration normal) =>
      reduced(context) ? Duration.zero : normal;
}

/// Keeps iOS Reduce Motion changes in sync with the widget tree.
class MotionSettings extends StatefulWidget {
  const MotionSettings({super.key, required this.child});
  final Widget child;
  @override
  State<MotionSettings> createState() => _MotionSettingsState();
}

class _MotionSettingsState extends State<MotionSettings>
    with WidgetsBindingObserver {
  late bool _reduceMotion;
  @override
  void initState() {
    super.initState();
    _reduceMotion = WidgetsBinding
        .instance
        .platformDispatcher
        .accessibilityFeatures
        .reduceMotion;
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAccessibilityFeatures() {
    final value = WidgetsBinding
        .instance
        .platformDispatcher
        .accessibilityFeatures
        .reduceMotion;
    if (value != _reduceMotion) setState(() => _reduceMotion = value);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _MotionScope(reduced: _reduceMotion, child: widget.child);
}

class _MotionScope extends InheritedWidget {
  const _MotionScope({required this.reduced, required super.child});
  final bool reduced;
  static bool? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_MotionScope>()?.reduced;
  @override
  bool updateShouldNotify(_MotionScope oldWidget) =>
      reduced != oldWidget.reduced;
}

/// Retains the native iOS back gesture while removing route movement when requested.
class MotionAwareCupertinoTransitionsBuilder
    extends CupertinoPageTransitionsBuilder {
  const MotionAwareCupertinoTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (AppMotion.reduced(context)) {
      return super.buildTransitions(
        route,
        context,
        kAlwaysCompleteAnimation,
        kAlwaysDismissedAnimation,
        child,
      );
    }
    return super.buildTransitions(
      route,
      context,
      animation,
      secondaryAnimation,
      child,
    );
  }

  @override
  DelegatedTransitionBuilder? get delegatedTransition =>
      (context, animation, secondaryAnimation, allowSnapshotting, child) {
        if (AppMotion.reduced(context)) return child;
        return super.delegatedTransition?.call(
          context,
          animation,
          secondaryAnimation,
          allowSnapshotting,
          child,
        );
      };
}

/// A restrained transition for desktop and browser routes.
class SoftPageTransitionsBuilder extends PageTransitionsBuilder {
  const SoftPageTransitionsBuilder();
  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (AppMotion.reduced(context)) return child;
    final curved = animation.drive(CurveTween(curve: AppMotion.curve));
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, .025),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}

/// Adds touch feedback without changing the button's semantics or tap target.
class PressFeedback extends StatefulWidget {
  const PressFeedback({super.key, required this.enabled, required this.child});
  final bool enabled;
  final Widget child;
  @override
  State<PressFeedback> createState() => _PressFeedbackState();
}

class _PressFeedbackState extends State<PressFeedback> {
  bool _pressed = false;
  void _setPressed(bool value) {
    if (_pressed != value && mounted) setState(() => _pressed = value);
  }

  @override
  void didUpdateWidget(covariant PressFeedback oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled) _pressed = false;
  }

  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: widget.enabled ? (_) => _setPressed(true) : null,
    onPointerUp: (_) => _setPressed(false),
    onPointerCancel: (_) => _setPressed(false),
    child: AnimatedScale(
      scale: widget.enabled && _pressed && !AppMotion.reduced(context)
          ? .98
          : 1,
      duration: AppMotion.duration(context, AppMotion.quick),
      curve: AppMotion.curve,
      child: widget.child,
    ),
  );
}
