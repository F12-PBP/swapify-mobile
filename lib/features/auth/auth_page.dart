import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:swapify_mobile/core/api/api_client.dart';

import '../catalog/screens/catalog_page.dart';

import '../../core/theme/app_theme.dart';
import '../../core/motion/app_motion.dart';
import '../../core/widgets/app_snackbar.dart';
import 'auth_widgets.dart';
import 'session_controller.dart';

class AuthPage extends StatefulWidget {
  const AuthPage({super.key, required this.session});
  final SessionController session;
  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final form = GlobalKey<FormState>();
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
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: AppMotion.duration(context, AppMotion.transition),
    switchInCurve: AppMotion.curve,
    switchOutCurve: Curves.easeIn,
    child: welcome
        ? WelcomePage(
            key: const ValueKey('welcome'),
            api: widget.session.api,
            onSignIn: () => setState(() {
              welcome = false;
              register = false;
            }),
            onRegister: () => setState(() {
              welcome = false;
              register = true;
            }),
          )
        : KeyedSubtree(key: const ValueKey('auth'), child: _buildForm(context)),
  );

  Widget _buildForm(BuildContext context) => Scaffold(
    backgroundColor: Colors.white,
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 16,
                ),
                child: IntrinsicHeight(
                  child: Form(
                    key: form,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            IconButton(
                              tooltip: 'Back to welcome',
                              onPressed: busy
                                  ? null
                                  : () => setState(() {
                                      welcome = true;
                                      error = null;
                                    }),
                              icon: const Icon(Icons.arrow_back),
                              style: IconButton.styleFrom(
                                backgroundColor: fieldFill,
                              ),
                            ),
                            const SizedBox(width: 12),
                            const BrandLogo(),
                          ],
                        ),
                        const SizedBox(height: 28),
                        AnimatedSwitcher(
                          duration: AppMotion.duration(
                            context,
                            AppMotion.transition,
                          ),
                          switchInCurve: AppMotion.curve,
                          switchOutCurve: Curves.easeIn,
                          child: DesignHeading(
                            key: ValueKey(register),
                            title: register
                                ? 'Welcome, swapper!'
                                : 'Hello again.',
                            subtitle: 'Your wardrobe’s next favourite is waiting for you.',
                          ),
                        ),
                        const SizedBox(height: 20),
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
                                          TextCapitalization.words,
                                    ),
                                    const SizedBox(height: 12),
                                  ],
                                )
                              : const SizedBox(width: double.infinity),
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
                            onPressed: () => setState(() => obscure = !obscure),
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
                                      validator: (v) => v != password.text
                                          ? 'Passwords do not match.'
                                          : requiredField(v),
                                    ),
                                    const SizedBox(height: 16),
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        SizedBox(
                                          width: 24,
                                          height: 24,
                                          child: Checkbox(
                                            value: agreement,
                                            onChanged: (v) => setState(
                                              () => agreement = v ?? false,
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
                              : const SizedBox(width: double.infinity),
                        ),
                        AnimatedSize(
                          duration: AppMotion.duration(
                            context,
                            AppMotion.transition,
                          ),
                          curve: AppMotion.curve,
                          alignment: Alignment.topCenter,
                          child: error == null
                              ? const SizedBox(width: double.infinity)
                              : Padding(
                                  padding: const EdgeInsets.only(top: 12),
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
                ),
              ),
            ),
          ),
        ),
      ),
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
    backgroundColor: const Color(0xfff8f4f4),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: (constraints.maxHeight - 24).clamp(
                    0,
                    double.infinity,
                  ),
                ),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Flexible(
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: BrandLogo(),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          TextButton(
                            onPressed: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => Scaffold(
                                  appBar: AppBar(title: const Text('Explore')),
                                  body: SafeArea(
                                    child: CatalogPage(
                                      api: api,
                                      initialPublicView: true,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                              minimumSize: const Size(0, 40),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text(
                                  'Explore',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: mutedText,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                SizedBox(
                                  width: 14,
                                  height: 14,
                                  child: SvgPicture.asset(
                                    '${assetPath}welcome_arrow.svg',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      const SizedBox(height: 32),
                      const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'Your next favourite.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: 'Fraunces',
                            color: darkRed,
                            fontSize: 36,
                            height: 40 / 36,
                            fontWeight: FontWeight.bold,
                          ),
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
                          fontSize: 36,
                          height: 40 / 36,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 20),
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
                      Center(
                        child: SizedBox(
                          width: 190.273,
                          height: 224.364,
                          child: const _BouncingSwapy(),
                        ),
                      ),
                      const Spacer(),
                      const SizedBox(height: 32),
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
            ),
          ),
        ),
      ),
    ),
  );
}

class _BouncingSwapy extends StatefulWidget {
  const _BouncingSwapy();

  @override
  State<_BouncingSwapy> createState() => _BouncingSwapyState();
}

class _BouncingSwapyState extends State<_BouncingSwapy>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (AppMotion.reduced(context)) {
      _controller.stop();
      _controller.value = 0;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, child) {
      final t = _controller.value;
      final double height;
      if (t < .38) {
        height = Curves.easeOutCubic.transform(t / .38);
      } else if (t < .70) {
        height = 1 - Curves.easeInCubic.transform((t - .38) / .32);
      } else {
        height = 0;
      }
      final squash = t >= .70 && t < .88
          ? 1 - ((t - .77).abs() / .11).clamp(0.0, 1.0)
          : 0.0;
      return Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.topCenter,
        children: [
          Positioned(
            bottom: 0,
            child: Opacity(
              opacity: 1 - .55 * height,
              child: Transform.scale(
                scale: 1 - .32 * height,
                child: ClipRect(
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    heightFactor: .12,
                    child: Image.asset(
                      '${assetPath}welcome_mascot.png',
                      width: 190.273,
                      height: 224.364,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Transform.translate(
            offset: Offset(0, -height * 30),
            child: Transform(
              alignment: Alignment.bottomCenter,
              transform: Matrix4.diagonal3Values(
                1 + .035 * squash,
                1 - .035 * squash,
                1,
              ),
              child: ClipRect(
                child: Align(
                  alignment: Alignment.topCenter,
                  heightFactor: .86,
                  child: Image.asset(
                    '${assetPath}welcome_mascot.png',
                    width: 190.273,
                    height: 224.364,
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    },
  );
}

String? requiredField(String? value) =>
    value == null || value.trim().isEmpty ? 'This field is required.' : null;
