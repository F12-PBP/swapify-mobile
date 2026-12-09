import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_snackbar.dart';
import '../../auth/session_controller.dart';
import '../../auth/auth_widgets.dart';
import '../../catalog/screens/catalog_page.dart';
import '../../reviews/review.dart';
import '../../reviews/review_repository.dart';
import '../../reviews/screens/reviews_page.dart';
import '../profile.dart';
import 'public_profile_page.dart';
import '../profile_forms.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key, required this.session, this.onOpenWardrobe});
  final SessionController session;
  final VoidCallback? onOpenWardrobe;
  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late Future<List<Review>> reviews;
  bool uploading = false;
  bool? _visible;
  @override
  void initState() {
    super.initState();
    reviews = _loadReviews();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible = TickerMode.valuesOf(context).enabled;
    if (visible && _visible == false) {
      reviews = _loadReviews();
    }
    _visible = visible;
  }

  Future<List<Review>> _loadReviews() =>
      ReviewRepository(widget.session.api)
          .forUser(widget.session.profile!.username);
  Future<void> _refresh() async {
    try {
      await widget.session.refresh();
      if (mounted) {
        setState(() {
          reviews = _loadReviews();
        });
      }
    } catch (e) {
      if (mounted) {
        showAppMessage(context, e.toString(), kind: AppMessageKind.error);
      }
    }
  }

  Future<void> _edit(FormMode mode) => Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => Scaffold(
        appBar: AppBar(
          title: const Text('Edit profile'),
          backgroundColor: Colors.white,
        ),
        body: ProfileForm(session: widget.session, mode: mode),
      ),
    ),
  );
  Future<void> _photo() async {
    try {
      final file = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (file != null && mounted) {
        setState(() => uploading = true);
        await widget.session.photo(file);
        if (mounted) {
          showAppMessage(
            context,
            'Profile photo updated.',
            kind: AppMessageKind.success,
          );
        }
      }
    } catch (e) {
      if (mounted) {
        showAppMessage(context, e.toString(), kind: AppMessageKind.error);
      }
    } finally {
      if (mounted) setState(() => uploading = false);
    }
  }

  Future<void> _logout() async {
    try {
      await widget.session.logout();
    } catch (e) {
      if (mounted) {
        showAppMessage(context, e.toString(), kind: AppMessageKind.error);
      }
    }
  }

  void _openWardrobe() {
    if (widget.onOpenWardrobe != null) {
      widget.onOpenWardrobe!();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (routeContext) => CatalogPage(
          api: widget.session.api,
          locationLabelBuilder: () => widget.session.profile?.city,
          onBack: () => Navigator.of(routeContext).pop(),
        ),
      ),
    );
  }

  void _search() => Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => PublicProfileSearch(session: widget.session),
    ),
  );
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.session,
    builder: (context, _) {
      final p = widget.session.profile;
      if (p == null) return const SizedBox.shrink();
      final location = [
        p.district,
        p.city,
        p.province,
      ].where((e) => e.isNotEmpty).join(', ');
      return Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: darkRed,
          foregroundColor: Colors.white,
          systemOverlayStyle: SystemUiOverlayStyle.light,
          automaticallyImplyLeading: false,
          centerTitle: true,
          title: const Text(
            'Profile',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          actions: [
            IconButton(
              tooltip: 'Edit profile',
              onPressed: () => _edit(FormMode.details),
              icon: SvgPicture.asset(
                'assets/images/profile/edit_header.svg',
                width: 20,
                height: 20,
                colorFilter: const ColorFilter.mode(
                  Colors.white,
                  BlendMode.srcIn,
                ),
              ),
              style: IconButton.styleFrom(
                backgroundColor: Colors.white.withValues(alpha: .16),
              ),
            ),
          ],
        ),
        body: RefreshIndicator(
          onRefresh: _refresh,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.zero,
                children: [
                  Container(
                    clipBehavior: Clip.antiAlias,
                    decoration: const BoxDecoration(
                      color: darkRed,
                      borderRadius: BorderRadius.vertical(
                        bottom: Radius.circular(28),
                      ),
                    ),
                    child: Stack(
                      children: [
                        Positioned(
                          right: -80,
                          top: -80,
                          child: SvgPicture.asset(
                            'assets/images/profile/deco_dark.svg',
                            width: 220,
                            height: 220,
                          ),
                        ),
                        Positioned(
                          left: -50,
                          top: 110,
                          child: SvgPicture.asset(
                            'assets/images/profile/deco_light.svg',
                            width: 120,
                            height: 120,
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Center(
                                child: Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(3),
                                      decoration: const BoxDecoration(
                                        color: Colors.white,
                                        shape: BoxShape.circle,
                                      ),
                                      child: ProfileAvatar(
                                        profile: p,
                                        radius: 41,
                                      ),
                                    ),
                                    Positioned(
                                      right: -2,
                                      bottom: -2,
                                      child: InkWell(
                                        onTap: uploading ? null : _photo,
                                        borderRadius: BorderRadius.circular(18),
                                        child: Container(
                                          width: 28,
                                          height: 28,
                                          decoration: BoxDecoration(
                                            color: const Color(0xffefb646),
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: darkRed,
                                              width: 2,
                                            ),
                                          ),
                                          child: Center(
                                            child: uploading
                                                ? const SizedBox(
                                                    width: 14,
                                                    height: 14,
                                                    child:
                                                        CircularProgressIndicator(
                                                          strokeWidth: 2,
                                                          color: Colors.white,
                                                        ),
                                                  )
                                                : SizedBox(
                                                    width: 14,
                                                    height: 14,
                                                    child: SvgPicture.asset(
                                                      'assets/images/profile/pencil_hero.svg',
                                                    ),
                                                  ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 12),
                              Center(
                                child: Text(
                                  p.displayName,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontFamily: 'Fraunces',
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Center(
                                child: Text(
                                  '@${p.username}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xfff2c6c9),
                                  ),
                                ),
                              ),
                              if (location.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Center(
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      SizedBox(
                                        width: 11.333,
                                        height: 13.667,
                                        child: SvgPicture.asset(
                                          'assets/images/profile/location.svg',
                                          colorFilter: const ColorFilter.mode(
                                            Color(0xfff2c6c9),
                                            BlendMode.srcIn,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 5),
                                      Flexible(
                                        child: Text(
                                          location,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: Color(0xfff2c6c9),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                              if (p.bio.isNotEmpty) ...[
                                const SizedBox(height: 12),
                                Text(
                                  p.bio,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: Colors.white,
                                    height: 1.4,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 20),
                              FutureBuilder<List<Review>>(
                                future: reviews,
                                builder: (context, snapshot) {
                                  final values = snapshot.data;
                                  final rating =
                                      values == null || values.isEmpty
                                      ? '—'
                                      : (values.fold<int>(
                                                  0,
                                                  (sum, item) =>
                                                      sum + item.rating,
                                                ) /
                                                values.length)
                                            .toStringAsFixed(1);
                                  return Container(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 14,
                                      horizontal: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      border: Border.all(
                                        color: const Color(0xfff2dfe1),
                                      ),
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceAround,
                                      children: [
                                        Column(
                                          children: [
                                            Row(
                                              children: [
                                                SizedBox(
                                                  width: 16,
                                                  height: 16,
                                                  child: SvgPicture.asset(
                                                    'assets/images/profile/star.svg',
                                                  ),
                                                ),
                                                const SizedBox(width: 4),
                                                Text(
                                                  rating,
                                                  style: const TextStyle(
                                                    fontFamily: 'Fraunces',
                                                    fontSize: 20,
                                                    fontWeight: FontWeight.bold,
                                                    color: darkRed,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            Text(
                                              values == null
                                                  ? 'Rating'
                                                  : 'Rating (${values.length})',
                                              style: const TextStyle(
                                                fontSize: 10,
                                                color: mutedText,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const _UnavailableStat(
                                          title: 'Swaps done',
                                        ),
                                        const _UnavailableStat(title: 'Listed'),
                                      ],
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: DesignButton(
                                label: 'Edit Location',
                                outline: true,
                                onPressed: () => _edit(FormMode.location),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: DesignButton(
                                label: 'Edit Profile',
                                onPressed: () => _edit(FormMode.details),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        _SectionHeader(
                          title: 'My Preferences',
                          onEdit: () => _edit(FormMode.preferences),
                        ),
                        const SizedBox(height: 12),
                        if (p.preferences.isEmpty)
                          const Text(
                            'No preferences selected yet.',
                            style: TextStyle(fontSize: 14, color: mutedText),
                          )
                        else
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: p.preferences
                                .map((v) => _PreferenceTag(value: v))
                                .toList(),
                          ),
                        const SizedBox(height: 24),
                        _SectionHeader(
                          title: 'My Location',
                          onEdit: () => _edit(FormMode.location),
                        ),
                        const SizedBox(height: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Stack(
                            children: [
                              SizedBox(
                                height: 140,
                                width: double.infinity,
                                child: Image.asset(
                                  'assets/images/onboarding/map.png',
                                  fit: BoxFit.cover,
                                ),
                              ),
                              Positioned(
                                left: 6,
                                top: 6,
                                child: Container(
                                  color: Colors.white,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 5,
                                    vertical: 3,
                                  ),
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
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          location.isEmpty ? 'Add your area.' : location,
                          style: const TextStyle(
                            fontSize: 12,
                            color: mutedText,
                          ),
                        ),
                        const SizedBox(height: 24),
                        FutureBuilder<List<Review>>(
                          future: reviews,
                          builder: (context, snapshot) {
                            final values = snapshot.data;
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  children: [
                                    const Expanded(
                                      child: Text(
                                        'My Rating & Review',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    if (values != null && values.isNotEmpty)
                                      Text(
                                        '★ ${(values.fold<int>(0, (sum, item) => sum + item.rating) / values.length).toStringAsFixed(1)}/5 (${values.length})',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: darkRed,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                if (snapshot.connectionState !=
                                    ConnectionState.done)
                                  const Center(
                                    child: Padding(
                                      padding: EdgeInsets.all(12),
                                      child: CircularProgressIndicator(),
                                    ),
                                  )
                                else if (snapshot.hasError)
                                  TextButton(
                                    onPressed: () => setState(() {
                                      reviews = _loadReviews();
                                    }),
                                    child: const Text(
                                      'Could not load reviews. Try again',
                                    ),
                                  )
                                else if (values == null || values.isEmpty)
                                  const Text(
                                    'No reviews yet.',
                                    style: TextStyle(
                                      color: mutedText,
                                      fontSize: 14,
                                    ),
                                  )
                                else ...[
                                  ReviewCard(review: values.first),
                                  const SizedBox(height: 12),
                                  FilledButton(
                                    onPressed: () => Navigator.push(
                                      context,
                                      MaterialPageRoute<void>(
                                        builder: (_) =>
                                            ReviewsPage(reviews: values),
                                      ),
                                    ),
                                    style: FilledButton.styleFrom(
                                      backgroundColor: const Color(0xfffbfafa),
                                      foregroundColor: darkRed,
                                      elevation: 0,
                                    ),
                                    child: const Text('See all reviews'),
                                  ),
                                ],
                              ],
                            );
                          },
                        ),
                        const SizedBox(height: 24),
                        Container(
                          decoration: BoxDecoration(
                            border: Border.all(color: const Color(0xffede8e8)),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            children: [
                              ListTile(
                                leading: const Icon(Icons.checkroom_outlined),
                                title: const Text('My wardrobe'),
                                trailing: const Icon(Icons.chevron_right),
                                onTap: _openWardrobe,
                              ),
                              const Divider(height: 1),
                              ListTile(
                                leading: const Icon(
                                  Icons.person_search_outlined,
                                ),
                                title: const Text('Find a profile'),
                                trailing: const Icon(Icons.chevron_right),
                                onTap: _search,
                              ),
                              const Divider(height: 1),
                              ListTile(
                                leading: SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: SvgPicture.asset(
                                    'assets/images/profile/logout.svg',
                                  ),
                                ),
                                title: const Text(
                                  'Log out',
                                  style: TextStyle(color: Color(0xffe23b2f)),
                                ),
                                onTap: _logout,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}

class _UnavailableStat extends StatelessWidget {
  const _UnavailableStat({required this.title});
  final String title;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      const Text(
        '—',
        style: TextStyle(
          fontFamily: 'Fraunces',
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: darkRed,
        ),
      ),
      Text(title, style: const TextStyle(fontSize: 10, color: mutedText)),
    ],
  );
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.onEdit});
  final String title;
  final VoidCallback onEdit;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(
          title,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        ),
      ),
      TextButton(
        onPressed: onEdit,
        child: const Text(
          'Edit',
          style: TextStyle(fontSize: 12, color: darkRed),
        ),
      ),
    ],
  );
}

class _PreferenceTag extends StatelessWidget {
  const _PreferenceTag({required this.value});
  final String value;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      border: Border.all(color: const Color(0xffede8e8)),
      borderRadius: BorderRadius.circular(24),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 16,
          height: 16,
          child: SvgPicture.asset(
            value == 'bags'
                ? 'assets/images/profile/bag.svg'
                : 'assets/images/profile/shirt.svg',
          ),
        ),
        const SizedBox(width: 6),
        Text(
          styleChoices[value] ?? value,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
      ],
    ),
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
      if (mounted) {
        await Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => PublicProfilePage(
              api: widget.session.api,
              username: Profile.fromJson(result).username,
            ),
          ),
        );
      }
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
