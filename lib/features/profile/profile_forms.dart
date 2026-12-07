import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';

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
  int step = 1;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Set up your profile'),
      actions: [
        TextButton(
          onPressed: () async {
            try {
              await widget.session.logout();
            } catch (e) {
              if (context.mounted) {
                ScaffoldMessenger.of(context)
                    .showSnackBar(SnackBar(content: Text(e.toString())));
              }
            }
          },
          child: const Text('Sign out'),
        ),
      ],
    ),
    body: ProfileForm(
      session: widget.session,
      mode: step == 1
          ? FormMode.details
          : step == 2
          ? FormMode.location
          : FormMode.preferences,
      onboardingStep: step,
      onSaved: () {
        if (step < 3) setState(() => step++);
      },
    ),
  );
}

enum FormMode { details, location, preferences }

class ProfileForm extends StatefulWidget {
  const ProfileForm({
    super.key,
    required this.session,
    required this.mode,
    this.onboardingStep,
    this.onSaved,
  });
  final SessionController session;
  final FormMode mode;
  final int? onboardingStep;
  final VoidCallback? onSaved;
  @override
  State<ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends State<ProfileForm> {
  final form = GlobalKey<FormState>();
  late TextEditingController name, bio, district, city, province;
  late Set<String> selected;
  bool agreement = false, busy = false, resolving = false;
  String? error, locationToken;
  XFile? photo;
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
          photo: photo,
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
          Navigator.pop(context);
        }
      }
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final onboarding = widget.onboardingStep != null;
    final title = switch (widget.mode) {
      FormMode.details => 'Tell us about yourself',
      FormMode.location => 'Where do you swap?',
      FormMode.preferences => 'What do you love to wear?',
    };
    return Form(
      key: form,
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          if (onboarding)
            Text(
              'STEP ${widget.onboardingStep} OF 3',
              style: TextStyle(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
          const SizedBox(height: 12),
          Text(title, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 8),
          Text(switch (widget.mode) {
            FormMode.details => 'Give other swappers a little introduction.',
            FormMode.location => 'Your city helps people find nearby swaps.',
            FormMode.preferences =>
              'Choose the categories you are interested in.',
          }, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 24),
          if (widget.mode == FormMode.details) ...[
            TextFormField(
              controller: name,
              decoration: const InputDecoration(labelText: 'Display name'),
              validator: requiredField,
              maxLength: 225,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: bio,
              decoration: const InputDecoration(
                labelText: 'About you',
                alignLabelWithHint: true,
              ),
              maxLines: 4,
              maxLength: 1000,
            ),
            if (onboarding)
              OutlinedButton.icon(
                onPressed: busy
                    ? null
                    : () async {
                        try {
                          final file = await ImagePicker().pickImage(
                            source: ImageSource.gallery,
                          );
                          if (mounted && file != null) {
                            setState(() => photo = file);
                          }
                        } catch (e) {
                          if (mounted) {
                            setState(() => error = 'Could not select a photo.');
                          }
                        }
                      },
                icon: const Icon(Icons.add_a_photo_outlined),
                label: Text(
                  photo == null
                      ? 'Add a photo (optional)'
                      : 'Photo selected: ${photo!.name}',
                ),
              ),
          ],
          if (widget.mode == FormMode.location) ...[
            OutlinedButton.icon(
              onPressed: resolving || busy ? null : detect,
              icon: const Icon(Icons.my_location),
              label: Text(resolving ? 'Detecting…' : 'Use my current location'),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: district,
              decoration: const InputDecoration(
                labelText: 'District (optional)',
              ),
              onChanged: (_) => locationToken = null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: city,
              decoration: const InputDecoration(labelText: 'City or regency'),
              validator: requiredField,
              onChanged: (_) => locationToken = null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: province,
              decoration: const InputDecoration(labelText: 'Province'),
              validator: requiredField,
              onChanged: (_) => locationToken = null,
            ),
            if (onboarding)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: agreement,
                onChanged: (v) => setState(() => agreement = v ?? false),
                title: const Text(
                  'I understand that my city is visible on my listings, but my exact address is private.',
                ),
              ),
          ],
          if (widget.mode == FormMode.preferences)
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: styleChoices.entries
                  .map(
                    (e) => FilterChip(
                      label: Text(e.value),
                      selected: selected.contains(e.key),
                      onSelected: (v) => setState(() {
                        if (v) {
                          selected.add(e.key);
                        } else {
                          selected.remove(e.key);
                        }
                      }),
                    ),
                  )
                  .toList(),
            ),
          if (error != null) ...[
            const SizedBox(height: 16),
            Text(
              error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
          const SizedBox(height: 28),
          FilledButton(
            onPressed: busy || resolving ? null : submit,
            child: Text(
              busy
                  ? 'Saving…'
                  : onboarding && widget.onboardingStep != 3
                  ? 'Continue'
                  : onboarding
                  ? 'Finish setup'
                  : 'Save changes',
            ),
          ),
        ],
      ),
    );
  }
}
