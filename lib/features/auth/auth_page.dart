import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:swapify_mobile/core/api/api_client.dart';

import '../catalog/screens/catalog_page.dart';

import '../../core/theme/app_theme.dart';
import '../../core/motion/app_motion.dart';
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
    if (!form.currentState!.validate()) return;
    if (register && !agreement) {
      setState(() => error = 'Please agree to the community guidelines.');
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
      if (mounted) setState(() => error = e.toString());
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
                            if (register)
                              IconButton(
                                onPressed: busy
                                    ? null
                                    : () => setState(() {
                                        register = false;
                                        error = null;
                                      }),
                                icon: const Icon(Icons.arrow_back),
                                style: IconButton.styleFrom(
                                  backgroundColor: fieldFill,
                                ),
                              )
                            else
                              const BrandLogo(),
                          ],
                        ),
                        SizedBox(height: register ? 20 : 36),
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
                        if (error != null) ...[
                          const SizedBox(height: 12),
                          Text(
                            error!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                              fontSize: 13,
                            ),
                          ),
                        ],
                        const SizedBox(height: 20),
                        DesignButton(
                          label: busy
                              ? 'Please wait…'
                              : register
                              ? 'Create account'
                              : 'Sign in',
                          onPressed: busy ? null : submit,
                        ),
                        if (!register) const Spacer(),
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
                                child: _WelcomeLogo(),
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
                          child: Image.asset('${assetPath}welcome_mascot.png'),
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

class _WelcomeLogo extends StatelessWidget {
  const _WelcomeLogo();

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 32,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 56.448,
          height: 13.709,
          child: ClipRect(
            child: Stack(
              clipBehavior: Clip.hardEdge,
              children: [
                Positioned(
                  left: -11.973,
                  top: -36.987,
                  width: 79.79,
                  height: 87.68,
                  child: Image.asset(
                    '${assetPath}welcome_brand.png',
                    fit: BoxFit.fill,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 4),
        const Text(
          'Swapify',
          style: TextStyle(
            fontFamily: 'Fraunces',
            fontSize: 25.6,
            fontWeight: FontWeight.w600,
            letterSpacing: -1.2,
            color: darkRed,
          ),
        ),
        const Text(
          '.',
          style: TextStyle(
            fontFamily: 'Fraunces',
            fontSize: 25.6,
            fontWeight: FontWeight.w600,
            color: SwapifyColors.secondary,
          ),
        ),
      ],
    ),
  );
}

String? requiredField(String? value) =>
    value == null || value.trim().isEmpty ? 'This field is required.' : null;
