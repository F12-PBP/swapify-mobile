import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:swapify_mobile/core/api/api_client.dart';
import 'package:swapify_mobile/core/theme/app_theme.dart';
import 'package:swapify_mobile/features/profile/profile.dart';
import 'package:swapify_mobile/features/profile/widgets/profile_avatar.dart';
import 'package:swapify_mobile/features/reviews/review.dart';
import 'package:swapify_mobile/features/reviews/review_repository.dart';
import 'package:swapify_mobile/features/reviews/screens/reviews_page.dart';
import 'package:swapify_mobile/features/catalog/screens/discover_detail_page.dart';

class PublicProfilePage extends StatefulWidget {
  const PublicProfilePage({
    super.key,
    required this.api,
    required this.username,
  });
  final ApiClient api;
  final String username;

  @override
  State<PublicProfilePage> createState() => _PublicProfilePageState();
}

class _PublicProfilePageState extends State<PublicProfilePage> {
  late Future<Profile> _profile;
  late Future<List<Review>> _reviews;
  late Future<List<Map<String, dynamic>>> _pieces;
  bool _showAllPieces = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _profile = widget.api
        .request('GET', 'profiles/${Uri.encodeComponent(widget.username)}/')
        .then(Profile.fromJson);
    _reviews = ReviewRepository(widget.api).forUser(widget.username);
    _pieces = _loadPieces();
  }

  Future<List<Map<String, dynamic>>> _loadPieces() async {
    final pieces = <Map<String, dynamic>>[];
    var page = 1;
    while (true) {
      final response = await widget.api.request(
        'GET',
        'profiles/${Uri.encodeComponent(widget.username)}/clothing/?page=$page',
      );
      final results = response['results'];
      if (results is! List) {
        throw const FormatException('Invalid catalogue response');
      }
      pieces.addAll(
        results
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .where((item) => item['owner'] == widget.username),
      );
      if (response['next'] == null) return pieces;
      page++;
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.white,
    body: FutureBuilder<Profile>(
      future: _profile,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Could not load this profile.'),
                TextButton(
                  onPressed: () => setState(_load),
                  child: const Text('Try again'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Go back'),
                ),
              ],
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final profile = snapshot.data!;
        final location = [
          profile.district,
          profile.city,
          profile.province,
        ].where((part) => part.isNotEmpty).join(', ');
        return FutureBuilder<List<Review>>(
          future: _reviews,
          builder: (context, reviewSnapshot) {
            final reviews = reviewSnapshot.data;
            final average = reviews == null || reviews.isEmpty
                ? null
                : reviews.fold<int>(0, (sum, review) => sum + review.rating) /
                      reviews.length;
            return ListView(
              padding: EdgeInsets.zero,
              children: [
                Container(
                  decoration: const BoxDecoration(
                    color: SwapifyColors.primary,
                    borderRadius: BorderRadius.vertical(
                      bottom: Radius.circular(28),
                    ),
                  ),
                  child: SafeArea(
                    bottom: false,
                    child: Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Row(
                            children: [
                              IconButton(
                                onPressed: () => Navigator.pop(context),
                                icon: const Icon(Icons.chevron_left),
                                color: Colors.white,
                              ),
                              const Expanded(
                                child: Text(
                                  'Profile',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 48),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 3),
                          ),
                          child: ProfileAvatar(profile: profile, radius: 42),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          profile.displayName.isEmpty
                              ? profile.username
                              : profile.displayName,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontFamily: 'Fraunces',
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '@${profile.username}',
                          style: const TextStyle(
                            color: Color(0xffeac9cb),
                            fontSize: 12,
                          ),
                        ),
                        if (location.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              location,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        if (profile.bio.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(32, 10, 32, 0),
                            child: Text(
                              profile.bio,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        Container(
                          margin: const EdgeInsets.all(20),
                          padding: const EdgeInsets.symmetric(
                            vertical: 14,
                            horizontal: 20,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: [
                              _profileStat(
                                average?.toStringAsFixed(1) ?? '—',
                                reviews == null
                                    ? 'Rating'
                                    : 'Rating (${reviews.length})',
                                star: true,
                              ),
                              _profileStat(
                                profile.completedSwaps?.toString() ?? '—',
                                'Swaps done',
                              ),
                              _profileStat(
                                profile.listedCount?.toString() ?? '—',
                                'Listed',
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Listed pieces',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          FutureBuilder<List<Map<String, dynamic>>>(
                            future: _pieces,
                            builder: (context, snapshot) {
                              final count = snapshot.data?.length ?? 0;
                              if (count <= 2) return const SizedBox.shrink();
                              return TextButton(
                                onPressed: () => setState(
                                  () => _showAllPieces = !_showAllPieces,
                                ),
                                child: Text(
                                  _showAllPieces
                                      ? 'Show less'
                                      : 'See all $count',
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      FutureBuilder<List<Map<String, dynamic>>>(
                        future: _pieces,
                        builder: (context, snapshot) {
                          if (snapshot.hasError) {
                            return TextButton(
                              onPressed: () => setState(() {
                                _pieces = _loadPieces();
                              }),
                              child: const Text(
                                'Could not load pieces. Try again',
                              ),
                            );
                          }
                          if (!snapshot.hasData) {
                            return const Center(
                              child: CircularProgressIndicator(),
                            );
                          }
                          final pieces = snapshot.data!;
                          if (pieces.isEmpty) {
                            return const Text(
                              'No available pieces yet.',
                              style: TextStyle(color: SwapifyColors.muted),
                            );
                          }
                          return GridView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  crossAxisSpacing: 12,
                                  mainAxisSpacing: 12,
                                  childAspectRatio: .7,
                                ),
                            itemCount: _showAllPieces
                                ? pieces.length
                                : math.min(pieces.length, 2),
                            itemBuilder: (context, index) {
                              final item = pieces[index];
                              final photo = item['image_url']?.toString() ?? '';
                              return InkWell(
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute<void>(
                                    builder: (_) => DiscoverDetailPage(
                                      api: widget.api,
                                      item: item,
                                      related: pieces,
                                    ),
                                  ),
                                ),
                                child: Container(
                                  clipBehavior: Clip.antiAlias,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: SwapifyColors.border,
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: SizedBox(
                                          width: double.infinity,
                                          child: photo.isEmpty
                                              ? const ColoredBox(
                                                  color: Color(0xfff4f1f1),
                                                  child: Icon(Icons.checkroom),
                                                )
                                              : Image.network(
                                                  photo,
                                                  fit: BoxFit.cover,
                                                  errorBuilder: (_, _, _) =>
                                                      const Icon(
                                                        Icons.checkroom,
                                                      ),
                                                ),
                                        ),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.all(10),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              '${item['type'] ?? ''} · Size ${item['size'] ?? '—'}',
                                              style: const TextStyle(
                                                fontSize: 11,
                                                color: SwapifyColors.muted,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              item['name']?.toString() ?? '',
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w600,
                                                fontSize: 13,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      ),
                      const SizedBox(height: 24),
                      const Text(
                        'Preferences',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (profile.preferences.isEmpty)
                        const Text(
                          'No preferences shared yet.',
                          style: TextStyle(color: SwapifyColors.muted),
                        )
                      else
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final value in profile.preferences)
                              Chip(
                                label: Text(styleChoices[value] ?? value),
                                backgroundColor: Colors.white,
                                side: const BorderSide(
                                  color: SwapifyColors.border,
                                ),
                              ),
                          ],
                        ),
                      const SizedBox(height: 24),
                      const Text(
                        'Location',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 10),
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
                            const Positioned(
                              left: 8,
                              top: 8,
                              child: ColoredBox(
                                color: Colors.white,
                                child: Padding(
                                  padding: EdgeInsets.all(4),
                                  child: Text(
                                    'Example map',
                                    style: TextStyle(fontSize: 10),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        location.isEmpty ? 'Location not shared.' : location,
                        style: const TextStyle(color: SwapifyColors.muted),
                      ),
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          const Expanded(
                            child: Text(
                              'Ratings & Reviews',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          if (average != null)
                            Text(
                              '★ ${average.toStringAsFixed(1)} (${reviews!.length})',
                              style: const TextStyle(
                                color: SwapifyColors.primary,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (reviewSnapshot.hasError)
                        const Text('Could not load reviews.')
                      else if (reviews == null)
                        const Center(child: CircularProgressIndicator())
                      else if (reviews.isEmpty)
                        const Text(
                          'No reviews yet.',
                          style: TextStyle(color: SwapifyColors.muted),
                        )
                      else ...[
                        for (final review in reviews.take(2))
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: ReviewCard(review: review),
                          ),
                        if (reviews.length > 2)
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton(
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute<void>(
                                  builder: (_) => ReviewsPage(
                                    reviews: reviews,
                                    ownerName: profile.displayName.isEmpty
                                        ? profile.username
                                        : profile.displayName,
                                  ),
                                ),
                              ),
                              child: Text('See all ${reviews.length} reviews'),
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
              ],
            );
          },
        );
      },
    ),
  );
}

Widget _profileStat(String value, String label, {bool star = false}) => Column(
  children: [
    Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (star)
          const Icon(Icons.star_rounded, color: Color(0xff9e9766), size: 18),
        Text(
          value,
          style: const TextStyle(
            color: SwapifyColors.primary,
            fontFamily: 'Fraunces',
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    ),
    const SizedBox(height: 3),
    Text(
      label,
      style: const TextStyle(color: SwapifyColors.muted, fontSize: 10),
    ),
  ],
);
