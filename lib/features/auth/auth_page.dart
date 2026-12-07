import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/theme/app_theme.dart';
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
  Widget build(BuildContext context) {
    if (welcome) {
      return WelcomePage(
        onSignIn: () => setState(() {
          welcome = false;
          register = false;
        }),
        onRegister: () => setState(() {
          welcome = false;
          register = true;
        }),
      );
    }
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 8,
                ),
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
                          DesignHeading(
                            title: register
                                ? 'Welcome, swapper!'
                                : 'Hello again.',
                            subtitle: 'Your wardrobe’s next favourite is waiting for you.',
                          ),
                          const SizedBox(height: 20),
                          if (register) ...[
                            DesignField(
                              label: 'Name',
                              hint: 'Enter your name here...',
                              controller: name,
                              validator: requiredField,
                              textCapitalization: TextCapitalization.words,
                            ),
                            const SizedBox(height: 12),
                          ],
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
                              onPressed: () =>
                                  setState(() => obscure = !obscure),
                              icon: Icon(
                                obscure
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                size: 19,
                                color: const Color(0xff988385),
                              ),
                            ),
                          ),
                          if (register) ...[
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
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: Checkbox(
                                    value: agreement,
                                    onChanged: (v) =>
                                        setState(() => agreement = v ?? false),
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
}

class WelcomePage extends StatelessWidget {
  const WelcomePage({
    super.key,
    required this.onSignIn,
    required this.onRegister,
  });
  final VoidCallback onSignIn, onRegister;
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: SwapifyColors.primaryLight,
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 430),
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight - 24,
                ),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Align(
                        alignment: Alignment.centerLeft,
                        child: BrandLogo(),
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        height: 270,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Positioned(
                              left: 16,
                              child: Transform.rotate(
                                angle: -.227,
                                child: const _ClothingCard(
                                  image: 'knit.png',
                                  caption: 'A little softer.',
                                  mark: 'knit_mark.svg',
                                ),
                              ),
                            ),
                            Positioned(
                              right: 16,
                              child: Transform.rotate(
                                angle: .192,
                                child: const _ClothingCard(
                                  image: 'denim.png',
                                  caption: 'A new chapter.',
                                  mark: 'denim_mark.svg',
                                ),
                              ),
                            ),
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: darkRed,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: SwapifyColors.primaryLight,
                                  width: 3,
                                ),
                              ),
                              child: Center(
                                child: SizedBox(
                                  width: 22.322,
                                  height: 22.322,
                                  child: SvgPicture.asset(
                                    '${assetPath}swap.svg',
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Your next favourite.',
                        style: TextStyle(
                          fontFamily: 'Fraunces',
                          color: darkRed,
                          fontSize: 36,
                          height: 1.1,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Text(
                        'Already out there.',
                        style: TextStyle(
                          fontFamily: 'Fraunces',
                          color: SwapifyColors.secondary,
                          fontStyle: FontStyle.italic,
                          fontSize: 36,
                          height: 1.1,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'Swap the pieces you no longer reach for. Find something that feels like you. No price tags attached.',
                        style: TextStyle(
                          fontSize: 16,
                          height: 1.5,
                          color: mutedText,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          SizedBox(
                            width: 96,
                            height: 30,
                            child: Stack(
                              children: [
                                for (var i = 0; i < 3; i++)
                                  Positioned(
                                    left: i * 22.0,
                                    child: CircleAvatar(
                                      radius: 15,
                                      backgroundImage: AssetImage(
                                        '${assetPath}avatar${i + 1}.png',
                                      ),
                                    ),
                                  ),
                                const Positioned(
                                  left: 66,
                                  child: CircleAvatar(
                                    radius: 15,
                                    backgroundColor: Color(0xffefeee6),
                                    child: Text(
                                      '+2k',
                                      style: TextStyle(
                                        fontSize: 10,
                                        color: Color(0xff534d31),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Expanded(
                            child: Text(
                              'A community of thoughtful swappers.\nA fresh start for every piece.',
                              style: TextStyle(fontSize: 12, color: mutedText),
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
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
            ),
          ),
        ),
      ),
    ),
  );
}

class _ClothingCard extends StatelessWidget {
  const _ClothingCard({
    required this.image,
    required this.caption,
    required this.mark,
  });
  final String image, caption, mark;
  @override
  Widget build(BuildContext context) => Container(
    width: 160,
    padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(6),
      boxShadow: const [BoxShadow(color: Color(0x14000000), blurRadius: 16)],
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 151,
          height: 191,
          child: Image.asset('$assetPath$image', fit: BoxFit.cover),
        ),
        SizedBox(
          height: 32,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    caption,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontFamily: 'Fraunces',
                      color: darkRed,
                      fontSize: 11,
                    ),
                  ),
                ),
                SizedBox(
                  width: 12.755,
                  height: 12.755,
                  child: SvgPicture.asset('$assetPath$mark'),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

String? requiredField(String? value) =>
    value == null || value.trim().isEmpty ? 'This field is required.' : null;
