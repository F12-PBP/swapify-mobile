import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:swapify_mobile/core/api/api_client.dart';

import '../catalog/screens/catalog_page.dart';

import '../../core/theme/app_theme.dart';
import '../../core/motion/app_motion.dart';
import '../../core/motion/page_motion.dart';
import '../../core/widgets/app_snackbar.dart';
import '../../core/widgets/swapy/swapy_motion.dart';
import '../../core/widgets/swapy/swapy_poses.dart';
import 'auth_widgets.dart';
import 'session_controller.dart';

class AuthPage extends StatefulWidget {
  const AuthPage({super.key, required this.session});
  final SessionController session;
  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  // Replaced each time the form opens: the old form may still be on screen,
  // sliding away, while the new one slides in, and they can't share a key.
  var form = GlobalKey<FormState>();
  final username = TextEditingController(),
      name = TextEditingController(),
      password = TextEditingController(),
      confirm = TextEditingController();
  bool welcome = true,
      register = false,
      agreement = false,
      busy = false,
      obscure = true;
  String? error;
  @override
  void dispose() {
    username.dispose();
    name.dispose();
    password.dispose();
    confirm.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (!form.currentState!.validate()) {
      showAppMessage(
        context,
        'Please check the highlighted fields.',
        kind: AppMessageKind.error,
      );
      return;
    }
    if (register && !agreement) {
      const message = 'Please agree to the community guidelines.';
      setState(() => error = message);
      showAppMessage(context, message, kind: AppMessageKind.error);
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      if (register) {
        await widget.session.register({
          'username': username.text.trim(),
          'name': name.text.trim(),
          'password1': password.text,
          'password2': confirm.text,
          'community_agreement': agreement,
        });
      } else {
        await widget.session.login(username.text.trim(), password.text);
      }
    } catch (e) {
      if (mounted) {
        setState(() => error = e.toString());
        showAppMessage(context, e.toString(), kind: AppMessageKind.error);
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.light,
    child: ColoredBox(
      // Both screens are see-through while they swap: the hero fades and
      // the white sheet sinks or rises like a drawer over this red.
      color: PageMotion.background(context, darkRed),
      child: AnimatedSwitcher(
        duration: AppMotion.duration(context, AppMotion.sheet),
        switchInCurve: Curves.linear,
        switchOutCurve: Curves.linear,
        transitionBuilder: PageMotion.transition,
        child: welcome
            ? WelcomePage(
                key: const ValueKey('welcome'),
                api: widget.session.api,
                onSignIn: () => setState(() {
                  form = GlobalKey<FormState>();
                  welcome = false;
                  register = false;
                }),
                onRegister: () => setState(() {
                  form = GlobalKey<FormState>();
                  welcome = false;
                  register = true;
                }),
              )
            : KeyedSubtree(
                key: const ValueKey('auth'),
                child: _buildForm(context),
              ),
      ),
    ),
  );

  Widget _buildForm(BuildContext context) => Scaffold(
    backgroundColor: Colors.transparent,
    body: SafeArea(
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              padding: EdgeInsets.zero,
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Form(
                    key: form,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        PageFade(
                          child: _AuthHero(
                            register: register,
                            onBack: busy
                                ? null
                                : () => setState(() {
                                    welcome = true;
                                    error = null;
                                  }),
                            onExplore: () =>
                                _openExplore(context, widget.session.api),
                          ),
                        ),
                        Expanded(
                          child: PageSheet(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Container(
                                  padding: const EdgeInsets.fromLTRB(
                                    20,
                                    28,
                                    20,
                                    24,
                                  ),
                                  decoration: const BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.vertical(
                                      top: Radius.circular(28),
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      AnimatedSize(
                                        duration: AppMotion.duration(
                                          context,
                                          AppMotion.transition,
                                        ),
                                        curve: AppMotion.curve,
                                        alignment: Alignment.topCenter,
                                        child: register
                                            ? Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.stretch,
                                                children: [
                                                  DesignField(
                                                    label: 'Name',
                                                    hint: 'Enter your name here...',
                                                    controller: name,
                                                    validator: requiredField,
                                                    textCapitalization:
                                                        TextCapitalization
                                                            .words,
                                                  ),
                                                  const SizedBox(height: 12),
                                                ],
                                              )
                                            : const SizedBox(
                                                width: double.infinity,
                                              ),
                                      ),
                                      DesignField(
                                        label: 'Username',
                                        hint: 'Enter your username here...',
                                        controller: username,
                                        validator: requiredField,
                                      ),
                                      const SizedBox(height: 12),
                                      DesignField(
                                        label: 'Password',
                                        hint: 'Enter your password here...',
                                        controller: password,
                                        obscureText: obscure,
                                        validator: requiredField,
                                        suffix: IconButton(
                                          onPressed: () => setState(
                                            () => obscure = !obscure,
                                          ),
                                          icon: Icon(
                                            obscure
                                                ? Icons.visibility_off_outlined
                                                : Icons.visibility_outlined,
                                            size: 19,
                                            color: const Color(0xff988385),
                                          ),
                                        ),
                                      ),
                                      AnimatedSize(
                                        duration: AppMotion.duration(
                                          context,
                                          AppMotion.transition,
                                        ),
                                        curve: AppMotion.curve,
                                        alignment: Alignment.topCenter,
                                        child: register
                                            ? Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.stretch,
                                                children: [
                                                  const SizedBox(height: 12),
                                                  DesignField(
                                                    label: 'Confirm Password',
                                                    hint: 'Enter your password again here...',
                                                    controller: confirm,
                                                    obscureText: true,
                                                    validator: (v) =>
                                                        v != password.text
                                                        ? 'Passwords do not match.'
                                                        : requiredField(v),
                                                  ),
                                                  const SizedBox(height: 16),
                                                  Row(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      SizedBox(
                                                        width: 24,
                                                        height: 24,
                                                        child: Checkbox(
                                                          value: agreement,
                                                          onChanged: (v) =>
                                                              setState(
                                                                () =>
                                                                    agreement =
                                                                        v ??
                                                                        false,
                                                              ),
                                                          activeColor: darkRed,
                                                        ),
                                                      ),
                                                      const SizedBox(width: 10),
                                                      const Expanded(
                                                        child: Text(
                                                          'I agree to swap honestly, describe items accurately, and respect our community guidelines.',
                                                          style: TextStyle(
                                                            fontSize: 12,
                                                            color: mutedText,
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ],
                                              )
                                            : const SizedBox(
                                                width: double.infinity,
                                              ),
                                      ),
                                      AnimatedSize(
                                        duration: AppMotion.duration(
                                          context,
                                          AppMotion.transition,
                                        ),
                                        curve: AppMotion.curve,
                                        alignment: Alignment.topCenter,
                                        child: error == null
                                            ? const SizedBox(
                                                width: double.infinity,
                                              )
                                            : Padding(
                                                padding: const EdgeInsets.only(
                                                  top: 12,
                                                ),
                                                child: Text(
                                                  error!,
                                                  style: TextStyle(
                                                    color: Theme.of(context)
                                                        .colorScheme
                                                        .error,
                                                    fontSize: 13,
                                                  ),
                                                ),
                                              ),
                                      ),
                                      const SizedBox(height: 20),
                                      DesignButton(
                                        label: busy
                                            ? 'Please wait…'
                                            : register
                                            ? 'Create account'
                                            : 'Sign in',
                                        onPressed: busy ? null : submit,
                                      ),
                                      const SizedBox(height: 20),
                                      Center(
                                        child: TextButton(
                                          onPressed: busy
                                              ? null
                                              : () => setState(() {
                                                  register = !register;
                                                  error = null;
                                                }),
                                          child: Text(
                                            register
                                                ? 'Already part of the community?  Sign in'
                                                : 'New to Swapify?  Create an account',
                                            style: const TextStyle(
                                              fontSize: 14,
                                              color: darkRed,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                    ],
                                  ),
                                ),
                                const Expanded(
                                  child: ColoredBox(color: Colors.white),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

void _openExplore(BuildContext context, ApiClient api) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => Scaffold(
        appBar: AppBar(title: const Text('Explore')),
        body: SafeArea(child: CatalogPage(api: api, initialPublicView: true)),
      ),
    ),
  );
}

class _AuthHero extends StatelessWidget {
  const _AuthHero({
    required this.register,
    required this.onBack,
    required this.onExplore,
  });
  final bool register;
  final VoidCallback? onBack;
  final VoidCallback onExplore;

  @override
  Widget build(BuildContext context) => ClipRect(
    child: Stack(
      children: [
        Positioned(
          right: -60,
          top: -60,
          child: SvgPicture.asset(
            'assets/images/auth/deco_light.svg',
            width: 220,
            height: 220,
          ),
        ),
        Positioned(
          left: -30,
          top: 150,
          child: SvgPicture.asset(
            'assets/images/auth/deco_dark.svg',
            width: 90,
            height: 90,
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: 'Back to welcome',
                    onPressed: onBack,
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white24,
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: onExplore,
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Explore',
                          style: TextStyle(color: Colors.white, fontSize: 12),
                        ),
                        SizedBox(width: 4),
                        Icon(
                          Icons.arrow_forward,
                          color: Colors.white,
                          size: 14,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          register ? 'Welcome, swapper!' : 'Hello again.',
                          style: const TextStyle(
                            fontFamily: 'Fraunces',
                            fontWeight: FontWeight.bold,
                            fontSize: 30,
                            height: 1.2,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Your wardrobe’s next favourite is waiting for you.',
                          style: TextStyle(
                            color: Color(0xfff2c6c9),
                            fontSize: 14,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  SwapyMotion(
                    pose: register ? SwapyPoses.signUp : SwapyPoses.signIn,
                    width: 110,
                    height: 126,
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class WelcomePage extends StatelessWidget {
  const WelcomePage({
    super.key,
    required this.api,
    required this.onSignIn,
    required this.onRegister,
  });
  final ApiClient api;
  final VoidCallback onSignIn, onRegister;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: PageMotion.background(context, darkRed),
    body: SafeArea(
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: IntrinsicHeight(
                  child: Column(
                    children: [
                      PageFade(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 8,
                          ),
                          child: Row(
                            children: [
                              const Expanded(
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text.rich(
                                      TextSpan(
                                        children: [
                                          TextSpan(
                                            text: 'Swapify',
                                            style: TextStyle(
                                              color: Colors.white,
                                            ),
                                          ),
                                          TextSpan(
                                            text: '.',
                                            style: TextStyle(
                                              color: Color(0xffefb646),
                                            ),
                                          ),
                                        ],
                                      ),
                                      style: TextStyle(
                                        fontFamily: 'Fraunces',
                                        fontSize: 25.6,
                                        fontWeight: FontWeight.w600,
                                        letterSpacing: -1.2,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              TextButton(
                                onPressed: () => _openExplore(context, api),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      'Explore',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                      ),
                                    ),
                                    SizedBox(width: 4),
                                    Icon(
                                      Icons.arrow_forward,
                                      color: Colors.white,
                                      size: 14,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Expanded(
                        child: PageFade(
                          child: Center(
                            child: SwapyMotion(
                              pose: SwapyPoses.welcome,
                              width: 259.2,
                              height: 280.8,
                              style: SwapyMotionStyle.bounce,
                              mascotKey: const ValueKey('welcome-mascot'),
                              // The backdrop drifts in time with Swapy's hop.
                              backdropBuilder: (context, phase, loop, mascot) =>
                                  MascotBackdrop(
                                    phase: phase,
                                    loop: loop,
                                    child: mascot,
                                  ),
                            ),
                          ),
                        ),
                      ),
                      PageSheet(
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.fromLTRB(20, 28, 20, 32),
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.vertical(
                              top: Radius.circular(28),
                            ),
                          ),
                          child: Column(
                            children: [
                              const Text(
                                'Your next favourite.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'Fraunces',
                                  color: darkRed,
                                  fontSize: 30,
                                  height: 1.2,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Already out there.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontFamily: 'Fraunces',
                                  color: SwapifyColors.secondary,
                                  fontStyle: FontStyle.italic,
                                  fontSize: 30,
                                  height: 1.2,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 16),
                              const Text(
                                'Swap the pieces you no longer reach for. Find something that feels like you. No price tags attached.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 16,
                                  height: 1.5,
                                  color: mutedText,
                                ),
                              ),
                              const SizedBox(height: 20),
                              DesignButton(
                                label: 'Create an account',
                                onPressed: onRegister,
                              ),
                              const SizedBox(height: 12),
                              DesignButton(
                                label: 'I already have an account',
                                onPressed: onSignIn,
                                outline: true,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

String? requiredField(String? value) =>
    value == null || value.trim().isEmpty ? 'This field is required.' : null;
