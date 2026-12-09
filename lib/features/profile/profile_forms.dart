import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../auth/auth_widgets.dart';
import '../../core/motion/app_motion.dart';
import '../../core/motion/page_motion.dart';
import '../../core/widgets/app_snackbar.dart';
import '../../core/widgets/swapy/swapy_motion.dart';
import '../../core/widgets/swapy/swapy_poses.dart';

import '../auth/auth_page.dart';
import '../auth/session_controller.dart';
import 'profile.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key, required this.session});
  final SessionController session;
  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final _pages = PageController();
  int step = 1;
  bool busy = false;

  void changeStep(int next) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => step = next);
    final duration = AppMotion.duration(context, AppMotion.page);
    if (duration == Duration.zero) {
      _pages.jumpToPage(next - 1);
    } else {
      _pages.animateToPage(
        next - 1,
        duration: duration,
        curve: AppMotion.pageCurve,
      );
    }
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.light,
    child: Scaffold(
      backgroundColor: PageMotion.background(context, darkRed),
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: Column(
              children: [
                PageFade(
                  child: _OnboardingHeader(
                    session: widget.session,
                    step: step,
                    busy: busy,
                    onBack: step > 1 ? () => changeStep(step - 1) : null,
                  ),
                ),
                Expanded(
                  child: PageSheet(
                    child: Container(
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(28),
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: PageView(
                        controller: _pages,
                        physics: const NeverScrollableScrollPhysics(),
                        children: [
                          for (var index = 1; index <= 3; index++)
                            ProfileForm(
                              session: widget.session,
                              mode: FormMode.values[index - 1],
                              onboardingStep: index,
                              showOnboardingHeader: false,
                              onBusyChanged: (value) {
                                if (mounted) setState(() => busy = value);
                              },
                              onBack: index > 1
                                  ? () => changeStep(index - 1)
                                  : null,
                              onSaved: () {
                                if (index < 3 && step == index) {
                                  changeStep(index + 1);
                                }
                              },
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _OnboardingHeader extends StatelessWidget {
  const _OnboardingHeader({
    required this.session,
    required this.step,
    this.onBack,
    this.busy = false,
  });
  final SessionController session;
  final int step;
  final VoidCallback? onBack;
  final bool busy;
  @override
  Widget build(BuildContext context) {
    final title = switch (step) {
      1 => 'First, a little hello.',
      2 => 'Good finds, closer to home.',
      _ => 'What feels like you?',
    };
    final subtitle = switch (step) {
      1 =>
        'A familiar face and a few thoughtful words make for better exchanges.',
      2 => 'Tell us your city so your community can find you. Your exact address is never shared.',
      _ => 'Choose the pieces you love. You can always explore everything and change these later.',
    };
    final artwork = switch (step) {
      1 => SwapyPoses.onboardingProfile,
      2 => SwapyPoses.onboardingLocation,
      _ => SwapyPoses.onboardingStyle,
    };
    final pageDuration = AppMotion.duration(context, AppMotion.page);
    return ClipRect(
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
            top: 170,
            child: SvgPicture.asset(
              'assets/images/auth/deco_dark.svg',
              width: 90,
              height: 90,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    if (onBack != null)
                      IconButton(
                        onPressed: busy ? null : onBack,
                        icon: const Icon(Icons.arrow_back, color: Colors.white),
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white24,
                        ),
                      )
                    else
                      const SizedBox(height: 40),
                    const Spacer(),
                    TextButton(
                      onPressed: busy
                          ? null
                          : () async {
                              try {
                                await session.logout();
                              } catch (e) {
                                if (context.mounted) {
                                  showAppMessage(
                                    context,
                                    e.toString(),
                                    kind: AppMessageKind.error,
                                  );
                                }
                              }
                            },
                      child: const Text(
                        'Sign out',
                        style: TextStyle(color: Colors.white, fontSize: 12),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Step $step of 3',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xffefb646),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Flexible(
                      child: Text(
                        switch (step) {
                          1 => 'A little about you',
                          2 => 'Your neighbourhood',
                          _ => 'Your kind of style',
                        },
                        textAlign: TextAlign.right,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Color(0xfff2c6c9),
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: List.generate(
                    3,
                    (i) => Expanded(
                      child: AnimatedContainer(
                        duration: AppMotion.duration(context, AppMotion.page),
                        curve: AppMotion.pageCurve,
                        height: 4,
                        margin: EdgeInsets.only(right: i == 2 ? 0 : 6),
                        decoration: BoxDecoration(
                          color: i < step
                              ? const Color(0xffefb646)
                              : const Color(0xff4e1016),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      // The copy for the next step rises in as the old one
                      // fades, and the header eases to its new height.
                      child: AnimatedSize(
                        duration: pageDuration,
                        curve: AppMotion.pageCurve,
                        alignment: Alignment.topLeft,
                        child: AnimatedSwitcher(
                          duration: pageDuration,
                          switchInCurve: const Interval(
                            .35,
                            1,
                            curve: Curves.easeOutCubic,
                          ),
                          switchOutCurve: const Interval(
                            0,
                            .4,
                            curve: Curves.easeInCubic,
                          ),
                          layoutBuilder: (current, previous) => Stack(
                            alignment: Alignment.topLeft,
                            children: [...previous, ?current],
                          ),
                          transitionBuilder: (child, animation) =>
                              FadeTransition(
                                opacity: animation,
                                child: SlideTransition(
                                  position: Tween(
                                    begin: const Offset(0, .12),
                                    end: Offset.zero,
                                  ).animate(animation),
                                  child: child,
                                ),
                              ),
                          child: Column(
                            key: ValueKey(step),
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                title,
                                style: const TextStyle(
                                  fontFamily: 'Fraunces',
                                  fontSize: 30,
                                  height: 1.2,
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                subtitle,
                                style: const TextStyle(
                                  fontSize: 14,
                                  height: 1.45,
                                  color: Color(0xfff2c6c9),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    AnimatedSwitcher(
                      duration: pageDuration,
                      switchInCurve: const Interval(
                        .3,
                        1,
                        curve: Curves.easeOutCubic,
                      ),
                      switchOutCurve: const Interval(
                        0,
                        .4,
                        curve: Curves.easeInCubic,
                      ),
                      transitionBuilder: (child, animation) => FadeTransition(
                        opacity: animation,
                        child: ScaleTransition(
                          scale: Tween(begin: .8, end: 1.0).animate(animation),
                          child: child,
                        ),
                      ),
                      child: SwapyMotion(
                        key: ValueKey(step),
                        pose: artwork,
                        width: 110,
                        height: 120,
                        style: step == 2
                            ? SwapyMotionStyle.drive
                            : SwapyMotionStyle.float,
                      ),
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
}

enum FormMode { details, location, preferences }

class ProfileForm extends StatefulWidget {
  const ProfileForm({
    super.key,
    required this.session,
    required this.mode,
    this.onboardingStep,
    this.onSaved,
    this.onBack,
    this.pickImage,
    this.showOnboardingHeader = true,
    this.onBusyChanged,
  });
  final SessionController session;
  final FormMode mode;
  final int? onboardingStep;
  final VoidCallback? onSaved;
  final VoidCallback? onBack;
  final Future<XFile?> Function()? pickImage;
  final bool showOnboardingHeader;
  final ValueChanged<bool>? onBusyChanged;
  @override
  State<ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends State<ProfileForm>
    with AutomaticKeepAliveClientMixin<ProfileForm> {
  @override
  bool get wantKeepAlive => widget.onboardingStep != null;
  final form = GlobalKey<FormState>();
  late TextEditingController name, bio, district, city, province;
  late Set<String> selected;
  bool agreement = false, busy = false, resolving = false;
  String? error, locationToken;
  XFile? photo;
  Uint8List? photoBytes;
  bool pickingPhoto = false;
  @override
  void initState() {
    super.initState();
    final p = widget.session.profile!;
    name = TextEditingController(text: p.displayName);
    bio = TextEditingController(text: p.bio);
    district = TextEditingController(text: p.district);
    city = TextEditingController(text: p.city);
    province = TextEditingController(text: p.province);
    selected = p.preferences.toSet();
  }

  @override
  void dispose() {
    for (final c in [name, bio, district, city, province]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> detect() async {
    setState(() {
      resolving = true;
      error = null;
    });
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw Exception('Turn on location services to detect your area.');
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw Exception(
          'Location permission is unavailable. You can enter your area manually.',
        );
      }
      final position = await Geolocator.getCurrentPosition();
      final result = await widget.session.resolve(
        position.latitude,
        position.longitude,
      );
      district.text = result['district'] as String? ?? '';
      city.text = result['city'] as String? ?? '';
      province.text = result['province'] as String? ?? '';
      locationToken = result['location_token'] as String?;
    } catch (e) {
      if (mounted) {
        setState(() => error = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => resolving = false);
    }
  }

  Future<void> submit() async {
    if (!form.currentState!.validate()) return;
    if (widget.onboardingStep == 2 && !agreement) {
      setState(() => error = 'Please confirm how your location is shared.');
      return;
    }
    widget.onBusyChanged?.call(true);
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final data = switch (widget.mode) {
        FormMode.details => <String, dynamic>{
          'display_name': name.text.trim(),
          'bio': bio.text.trim(),
        },
        FormMode.location => <String, dynamic>{
          'district': district.text.trim(),
          'city': city.text.trim(),
          'province': province.text.trim(),
          if (locationToken != null) 'location_token': locationToken,
          if (widget.onboardingStep != null) 'location_agreement': agreement,
        },
        FormMode.preferences => <String, dynamic>{
          'preferences': selected.toList(),
        },
      };
      if (widget.onboardingStep != null) {
        await widget.session.onboard(
          widget.onboardingStep!,
          data,
          photo: widget.onboardingStep == 1 ? photo : null,
        );
      } else if (widget.mode == FormMode.location) {
        await widget.session.location(data);
      } else {
        await widget.session.update(data);
      }
      if (mounted) {
        if (widget.onSaved != null) {
          widget.onSaved!();
        } else {
          showAppMessage(
            context,
            'Your profile has been updated.',
            kind: AppMessageKind.success,
          );
          Navigator.pop(context);
        }
      }
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) {
        setState(() => busy = false);
        widget.onBusyChanged?.call(false);
      }
    }
  }

  Future<void> pickPhoto() async {
    setState(() {
      pickingPhoto = true;
      error = null;
    });
    try {
      final file =
          await (widget.pickImage?.call() ??
              ImagePicker().pickImage(source: ImageSource.gallery));
      if (file == null) return;
      final extension = file.name.toLowerCase().split('.').last;
      if (!['jpg', 'jpeg', 'png', 'webp'].contains(extension) ||
          await file.length() > 5 * 1024 * 1024) {
        throw Exception('Choose a JPG, PNG, or WebP image up to 5 MB.');
      }
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty || bytes.length > 5 * 1024 * 1024) {
        throw Exception('Choose a JPG, PNG, or WebP image up to 5 MB.');
      }
      if (mounted) {
        setState(() {
          photo = file;
          photoBytes = bytes;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => error = e.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) setState(() => pickingPhoto = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final onboarding = widget.onboardingStep != null;
    final title = switch (widget.mode) {
      FormMode.details =>
        onboarding ? 'First, a little hello.' : 'Edit profile',
      FormMode.location =>
        onboarding ? 'Good finds, closer to home.' : 'Edit location',
      FormMode.preferences =>
        onboarding ? 'What feels like you?' : 'Style preferences',
    };
    final subtitle = switch (widget.mode) {
      FormMode.details =>
        'A familiar face and a few thoughtful words make for better exchanges.',
      FormMode.location => 'Tell us your city so your community can find you. Your exact address is never shared.',
      FormMode.preferences => 'Choose the pieces you love. You can always explore everything and change these later.',
    };
    final order = [
      'tops',
      'outerwear',
      'bottoms',
      'dresses',
      'bags',
      'accessories',
      'shoes',
    ];
    return Form(
      key: form,
      child: LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight - 24),
            child: IntrinsicHeight(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (onboarding && widget.showOnboardingHeader)
                    _OnboardingHeader(
                      session: widget.session,
                      step: widget.onboardingStep!,
                      onBack: widget.onBack,
                      busy: busy,
                    ),
                  if (!onboarding) ...[
                    DesignHeading(title: title, subtitle: subtitle),
                    const SizedBox(height: 20),
                  ],
                  if (widget.mode == FormMode.details) ...[
                    if (onboarding) ...[
                      InkWell(
                        onTap: busy || pickingPhoto ? null : pickPhoto,
                        child: Row(
                          children: [
                            SizedBox(
                              width: 72,
                              height: 72,
                              child: AnimatedSwitcher(
                                duration: AppMotion.duration(
                                  context,
                                  AppMotion.transition,
                                ),
                                switchInCurve: AppMotion.curve,
                                layoutBuilder:
                                    (currentChild, previousChildren) => Stack(
                                      fit: StackFit.expand,
                                      children: [
                                        ...previousChildren,
                                        ?currentChild,
                                      ],
                                    ),
                                child: ClipOval(
                                  key: photoBytes == null
                                      ? ValueKey(
                                          widget.session.profile?.photoUrl,
                                        )
                                      : ObjectKey(photoBytes),
                                  child: Builder(
                                    builder: (context) {
                                      final existingUrl =
                                          widget.session.profile?.photoUrl;
                                      Widget fallback() => ColoredBox(
                                        color: const Color(0xffefeee6),
                                        child: Center(
                                          child: Text(
                                            name.text.isEmpty
                                                ? '?'
                                                : name.text[0].toUpperCase(),
                                            style: const TextStyle(
                                              fontFamily: 'Fraunces',
                                              fontWeight: FontWeight.bold,
                                              fontSize: 24,
                                              color: Color(0xff534d31),
                                            ),
                                          ),
                                        ),
                                      );
                                      if (photoBytes != null) {
                                        return Image.memory(
                                          photoBytes!,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, _, _) => fallback(),
                                        );
                                      }
                                      if (existingUrl != null &&
                                          existingUrl.isNotEmpty) {
                                        return Image.network(
                                          existingUrl,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, _, _) => fallback(),
                                        );
                                      }
                                      return fallback();
                                    },
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    photo == null
                                        ? 'Add a profile photo'
                                        : 'Photo selected',
                                    style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    photo?.name ??
                                        'Optional — but faces build trust.',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Color(0xff988385),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                    ],
                    DesignField(
                      label: 'Display Name',
                      hint: 'Enter your display name...',
                      controller: name,
                      validator: requiredField,
                      maxLength: 225,
                    ),
                    const SizedBox(height: 14),
                    DesignField(
                      label: 'About you',
                      hint: 'Tell the community a bit about your style...',
                      controller: bio,
                      maxLines: 4,
                      maxLength: 1000,
                    ),
                  ],
                  if (widget.mode == FormMode.location) ...[
                    if (onboarding) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Stack(
                          alignment: Alignment.bottomCenter,
                          children: [
                            SizedBox(
                              height: 140,
                              width: double.infinity,
                              child: Image.asset(
                                '${assetPath}map.png',
                                fit: BoxFit.cover,
                              ),
                            ),
                            Positioned(
                              left: 6,
                              top: 6,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 3,
                                ),
                                color: Colors.white,
                                child: const Text(
                                  'Example map',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: mutedText,
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              right: 4,
                              bottom: 2,
                              child: Container(
                                color: Colors.white,
                                child: const Text(
                                  '© OpenStreetMap contributors',
                                  style: TextStyle(
                                    fontSize: 8,
                                    color: mutedText,
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              bottom: 10,
                              child: FilledButton.icon(
                                onPressed: resolving || busy ? null : detect,
                                style: FilledButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  foregroundColor: darkRed,
                                ),
                                icon: const Icon(
                                  Icons.location_on_outlined,
                                  size: 19,
                                ),
                                label: Text(
                                  resolving ? 'Detecting…' : 'Use my location',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ] else ...[
                      OutlinedButton.icon(
                        onPressed: resolving || busy ? null : detect,
                        icon: const Icon(Icons.my_location),
                        label: Text(
                          resolving ? 'Detecting…' : 'Use my current location',
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    DesignField(
                      label: 'District',
                      hint: 'Enter district (optional)',
                      controller: district,
                      onChanged: (_) => locationToken = null,
                    ),
                    const SizedBox(height: 12),
                    DesignField(
                      label: 'City',
                      hint: 'Enter city or regency',
                      controller: city,
                      validator: requiredField,
                      onChanged: (_) => locationToken = null,
                    ),
                    const SizedBox(height: 12),
                    DesignField(
                      label: 'Province',
                      hint: 'Enter province',
                      controller: province,
                      validator: requiredField,
                      onChanged: (_) => locationToken = null,
                    ),
                    if (onboarding) ...[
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
                              'I understand that my city is visible on my listings, but my exact address is private.',
                              style: TextStyle(fontSize: 12, color: mutedText),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                  if (widget.mode == FormMode.preferences) ...[
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: order.map((value) {
                        final active = selected.contains(value);
                        return SizedBox(
                          width:
                              (math.min(MediaQuery.sizeOf(context).width, 430) -
                                  60) /
                              3,
                          height:
                              (math.min(MediaQuery.sizeOf(context).width, 430) -
                                  60) /
                              3 /
                              1.14,
                          child: Semantics(
                            selected: active,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(16),
                              onTap: () => setState(() {
                                if (active) {
                                  selected.remove(value);
                                } else {
                                  selected.add(value);
                                }
                              }),
                              child: AnimatedContainer(
                                duration: AppMotion.duration(
                                  context,
                                  AppMotion.quick,
                                ),
                                curve: AppMotion.curve,
                                decoration: BoxDecoration(
                                  color: active
                                      ? const Color(0xfffbf4f5)
                                      : Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: active
                                        ? darkRed
                                        : const Color(0xffede8e8),
                                    width: active ? 1.5 : 1,
                                  ),
                                ),
                                child: Stack(
                                  children: [
                                    Center(
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          SizedBox(
                                            width: 28,
                                            height: 28,
                                            child: SvgPicture.asset(
                                              '$assetPath$value.svg',
                                              colorFilter: ColorFilter.mode(
                                                active
                                                    ? darkRed
                                                    : const Color(0xff514344),
                                                BlendMode.srcIn,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          Text(
                                            styleChoices[value]!,
                                            style: TextStyle(
                                              fontSize: 14,
                                              color: active
                                                  ? darkRed
                                                  : const Color(0xff514344),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Positioned(
                                      right: 8,
                                      top: 8,
                                      child: ExcludeSemantics(
                                        child: AnimatedScale(
                                          scale: active ? 1 : 0,
                                          duration: AppMotion.duration(
                                            context,
                                            AppMotion.quick,
                                          ),
                                          curve: AppMotion.curve,
                                          child: const CircleAvatar(
                                            radius: 10,
                                            backgroundColor: darkRed,
                                            child: Icon(
                                              Icons.check,
                                              size: 14,
                                              color: Colors.white,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xfff8f7f4),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${selected.length} selected — you can change these later.',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xff534d31),
                        ),
                      ),
                    ),
                  ],
                  if (error != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                  if (onboarding) const Spacer(),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      if (onboarding && widget.onBack != null) ...[
                        Expanded(
                          child: DesignButton(
                            label: 'Back',
                            outline: true,
                            onPressed: busy ? null : widget.onBack,
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      Expanded(
                        child: DesignButton(
                          label: busy
                              ? 'Saving…'
                              : onboarding && widget.onboardingStep != 3
                              ? 'Next'
                              : onboarding
                              ? 'Finish'
                              : 'Save changes',
                          onPressed: busy || resolving || pickingPhoto
                              ? null
                              : submit,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
