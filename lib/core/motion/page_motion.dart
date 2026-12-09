import 'package:flutter/widgets.dart';

import 'app_motion.dart';

/// Shares a page switch animation with the parts of the pages it switches,
/// so a white sheet can rise or sink like a drawer while the header fades.
///
/// Use [PageMotion.transition] as an [AnimatedSwitcher.transitionBuilder],
/// then wrap the sheet in [PageSheet] and the header in [PageFade]. Scopes
/// nest: a page inside two switchers follows both. Outside a scope both
/// widgets simply show their child.
class PageMotion extends InheritedWidget {
  const PageMotion._({
    required this.animation,
    required this.parent,
    required super.child,
  });

  final Animation<double> animation;
  final PageMotion? parent;

  /// Transition builder for an [AnimatedSwitcher] whose children use
  /// [PageSheet] and [PageFade]. Pair it with linear switch curves; the
  /// sheet and fade apply their own easing.
  static Widget transition(Widget child, Animation<double> animation) =>
      _PageMotionHost(animation: animation, child: child);

  /// Every page switch animation around [context], innermost first.
  static List<Animation<double>> of(BuildContext context) {
    final animations = <Animation<double>>[];
    var scope = context.dependOnInheritedWidgetOfExactType<PageMotion>();
    while (scope != null) {
      animations.add(scope.animation);
      scope = scope.parent;
    }
    return animations;
  }

  /// A page's background: [color] on its own, see-through inside a scope so
  /// the page it replaces stays visible behind it while it moves.
  static Color background(BuildContext context, Color color) =>
      of(context).isEmpty ? color : const Color(0x00000000);

  @override
  bool updateShouldNotify(PageMotion oldWidget) =>
      animation != oldWidget.animation || parent != oldWidget.parent;
}

class _PageMotionHost extends StatelessWidget {
  const _PageMotionHost({required this.animation, required this.child});
  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) => PageMotion._(
    animation: animation,
    parent: context.dependOnInheritedWidgetOfExactType<PageMotion>(),
    child: child,
  );
}

/// Eases [animation] with [enter] while it runs forward and with [exit]
/// (an ease-in in time) while it runs in reverse.
double _progress(Animation<double> animation, Curve enter, Curve exit) =>
    animation.status == AnimationStatus.reverse
    ? exit.flipped.transform(animation.value)
    : enter.transform(animation.value);

/// Slides its child up from below like a drawer when the page arrives, and
/// back down when it leaves.
class PageSheet extends StatelessWidget {
  const PageSheet({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final animations = PageMotion.of(context);
    if (animations.isEmpty) return child;
    return AnimatedBuilder(
      animation: Listenable.merge(animations),
      child: child,
      builder: (context, child) {
        var shown = 1.0;
        for (final animation in animations) {
          shown *= _progress(animation, AppMotion.enter, AppMotion.exit);
        }
        return FractionalTranslation(
          translation: Offset(0, 1 - shown),
          child: child,
        );
      },
    );
  }
}

/// Fades its child in, settling down from a little above, a beat after the
/// page arrives; fades it out early when the page leaves.
class PageFade extends StatelessWidget {
  const PageFade({super.key, required this.child});
  final Widget child;

  static const _enter = Interval(.25, 1, curve: Curves.easeOutCubic);
  static const _exit = Interval(0, .5, curve: Curves.easeInCubic);

  @override
  Widget build(BuildContext context) {
    final animations = PageMotion.of(context);
    if (animations.isEmpty) return child;
    return AnimatedBuilder(
      animation: Listenable.merge(animations),
      child: child,
      builder: (context, child) {
        var shown = 1.0;
        for (final animation in animations) {
          shown *= _progress(animation, _enter, _exit);
        }
        return Opacity(
          opacity: shown.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, -16 * (1 - shown)),
            child: child,
          ),
        );
      },
    );
  }
}
