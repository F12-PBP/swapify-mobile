import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/theme/app_theme.dart';
import '../../auth/session_controller.dart';
import '../../reviews/screens/reviews_page.dart';
import '../profile.dart';
import '../profile_forms.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key, required this.session});
  final SessionController session;
  Future<void> _edit(BuildContext context, FormMode mode) => Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => Scaffold(
        appBar: AppBar(title: const Text('Edit profile')),
        body: ProfileForm(session: session, mode: mode),
      ),
    ),
  );
  Future<void> _photo(BuildContext context) async {
    try {
      final file = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (file != null) await session.photo(file);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: session,
    builder: (context, _) {
      final p = session.profile;
      if (p == null) return const SizedBox.shrink();
      return Scaffold(
        appBar: AppBar(
          title: const Text('Profile'),
          actions: [
            IconButton(
              tooltip: 'Find a profile',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => PublicProfileSearch(session: session),
                ),
              ),
              icon: const Icon(Icons.person_search_outlined),
            ),
          ],
        ),
        body: RefreshIndicator(
          onRefresh: session.refresh,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  ProfileAvatar(profile: p, radius: 42),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          p.displayName,
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        Text(
                          '@${p.username}',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        TextButton(
                          onPressed: () => _photo(context),
                          child: const Text('Change photo'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              ProfileSection(
                title: 'About',
                action: () => _edit(context, FormMode.details),
                child: Text(
                  p.bio.isEmpty ? 'Add a little about yourself.' : p.bio,
                ),
              ),
              ProfileSection(
                title: 'Location',
                action: () => _edit(context, FormMode.location),
                child: Text(
                  [
                        p.district,
                        p.city,
                        p.province,
                      ].where((e) => e.isNotEmpty).join(', ').isEmpty
                      ? 'Add your area.'
                      : [
                          p.district,
                          p.city,
                          p.province,
                        ].where((e) => e.isNotEmpty).join(', '),
                ),
              ),
              ProfileSection(
                title: 'Style preferences',
                action: () => _edit(context, FormMode.preferences),
                child: p.preferences.isEmpty
                    ? const Text('No preferences selected yet.')
                    : Wrap(
                        spacing: 8,
                        children: p.preferences
                            .map((e) => Chip(label: Text(styleChoices[e] ?? e)))
                            .toList(),
                      ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(builder: (_) => const ReviewsPage()),
                ),
                icon: const Icon(Icons.star_outline),
                label: const Text('View reviews'),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () async {
                  try {
                    await session.logout();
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
        ),
      );
    },
  );
}

class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({super.key, required this.profile, this.radius = 42});
  final Profile profile;
  final double radius;
  @override
  Widget build(BuildContext context) => CircleAvatar(
    radius: radius,
    backgroundColor: SwapifyColors.primaryLight,
    foregroundColor: SwapifyColors.primary,
    foregroundImage: profile.photoUrl == null || profile.photoUrl!.isEmpty
        ? null
        : NetworkImage(profile.photoUrl!),
    child: Text(
      profile.displayName.isEmpty
          ? '?'
          : profile.displayName.substring(0, 1).toUpperCase(),
      style: const TextStyle(fontFamily: 'Fraunces', fontSize: 28),
    ),
  );
}

class ProfileSection extends StatelessWidget {
  const ProfileSection({
    super.key,
    required this.title,
    required this.child,
    this.action,
  });
  final String title;
  final Widget child;
  final VoidCallback? action;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: SwapifyColors.border),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: Theme.of(context).textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
            ),
            if (action != null)
              TextButton(onPressed: action, child: const Text('Edit')),
          ],
        ),
        const SizedBox(height: 8),
        child,
      ],
    ),
  );
}

class PublicProfileSearch extends StatefulWidget {
  const PublicProfileSearch({super.key, required this.session});
  final SessionController session;
  @override
  State<PublicProfileSearch> createState() => _PublicProfileSearchState();
}

class _PublicProfileSearchState extends State<PublicProfileSearch> {
  final username = TextEditingController();
  Profile? profile;
  String? error;
  bool busy = false;
  @override
  void dispose() {
    username.dispose();
    super.dispose();
  }

  Future<void> search() async {
    if (username.text.trim().isEmpty) return;
    setState(() {
      busy = true;
      error = null;
      profile = null;
    });
    try {
      final result = await widget.session.api.request(
        'GET',
        'profiles/${Uri.encodeComponent(username.text.trim())}/',
      );
      if (mounted) setState(() => profile = Profile.fromJson(result));
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Find a swapper')),
    body: ListView(
      padding: const EdgeInsets.all(24),
      children: [
        TextField(
          controller: username,
          decoration: const InputDecoration(labelText: 'Username'),
          onSubmitted: (_) => search(),
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: busy ? null : search,
          child: Text(busy ? 'Searching…' : 'Find profile'),
        ),
        if (error != null)
          Padding(padding: const EdgeInsets.only(top: 16), child: Text(error!)),
        if (profile != null) ...[
          const SizedBox(height: 28),
          ProfileAvatar(profile: profile!),
          const SizedBox(height: 12),
          Center(
            child: Text(
              profile!.displayName,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
          ),
          Center(child: Text('@${profile!.username}')),
          const SizedBox(height: 24),
          ProfileSection(
            title: 'About',
            child: Text(profile!.bio.isEmpty ? 'No bio yet.' : profile!.bio),
          ),
          ProfileSection(
            title: 'Location',
            child: Text(
              [
                profile!.district,
                profile!.city,
                profile!.province,
              ].where((e) => e.isNotEmpty).join(', '),
            ),
          ),
          ProfileSection(
            title: 'Style preferences',
            child: Text(
              profile!.preferences.map((e) => styleChoices[e] ?? e).join(', '),
            ),
          ),
        ],
      ],
    ),
  );
}
