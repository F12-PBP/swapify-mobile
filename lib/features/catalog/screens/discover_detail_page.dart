import 'package:flutter/material.dart';
import 'package:swapify_mobile/core/api/api_client.dart';
import 'package:swapify_mobile/core/theme/app_theme.dart';
import 'package:swapify_mobile/features/profile/profile.dart';
import 'package:swapify_mobile/features/swaps/widgets/propose_swap_sheet.dart';

class DiscoverDetailPage extends StatefulWidget {
  const DiscoverDetailPage({
    super.key,
    required this.api,
    required this.item,
    this.related = const [],
  });

  final ApiClient api;
  final Map<String, dynamic> item;
  final List<Map<String, dynamic>> related;

  @override
  State<DiscoverDetailPage> createState() => _DiscoverDetailPageState();
}

class _DiscoverDetailPageState extends State<DiscoverDetailPage> {
  int _imageIndex = 0;
  late final List<Map<String, dynamic>> _related =
      (widget.related
              .where((piece) => piece['uuid'] != widget.item['uuid'])
              .toList()
            ..shuffle())
          .take(2)
          .toList();

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    final images = (item['image_urls'] as List? ?? const [])
        .whereType<String>()
        .toList();
    final image = item['image_url']?.toString() ?? '';
    if (images.isEmpty && image.isNotEmpty) images.add(image);
    final methods = (item['exchange_methods'] as List? ?? const [])
        .whereType<String>()
        .toList();
    final owner = item['owner']?.toString() ?? '';
    return Scaffold(
      backgroundColor: Colors.white,
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Stack(
              children: [
                SizedBox(
                  height: 400,
                  child: PageView.builder(
                    itemCount: images.isEmpty ? 1 : images.length,
                    onPageChanged: (value) =>
                        setState(() => _imageIndex = value),
                    itemBuilder: (context, index) => images.isEmpty
                        ? const ColoredBox(
                            color: Color(0xFFF0EFEC),
                            child: Icon(Icons.checkroom_outlined, size: 60),
                          )
                        : Image.network(
                            images[index],
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const ColoredBox(
                              color: Color(0xFFF0EFEC),
                              child: Icon(Icons.broken_image_outlined),
                            ),
                          ),
                  ),
                ),
                Positioned(
                  top: MediaQuery.paddingOf(context).top + 8,
                  left: 16,
                  child: Material(
                    color: Colors.white,
                    shape: const CircleBorder(),
                    child: BackButton(color: SwapifyColors.text),
                  ),
                ),
                const Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: SizedBox(
                    height: 28,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(28),
                        ),
                      ),
                    ),
                  ),
                ),
                if (images.isNotEmpty)
                  Positioned(
                    right: 16,
                    bottom: 36,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        child: Text(
                          '${_imageIndex + 1}/${images.length}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          SliverToBoxAdapter(
            child: Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final label in [
                        item['condition']?.toString().replaceAll('_', ' '),
                        item['type']?.toString(),
                        'Size ${item['size'] ?? '—'}',
                      ])
                        if (label != null && label.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF7F3F3),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              label[0].toUpperCase() + label.substring(1),
                              style: const TextStyle(
                                fontSize: 12,
                                color: SwapifyColors.primary,
                              ),
                            ),
                          ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    item['name']?.toString() ?? 'Clothing item',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: SwapifyColors.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    item['description']?.toString() ?? '',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  if (owner.isNotEmpty) ...[
                    const SizedBox(height: 18),
                    InkWell(
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              _OwnerProfile(api: widget.api, username: owner),
                        ),
                      ),
                      borderRadius: BorderRadius.circular(16),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFAF3F3),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              backgroundColor: const Color(0xFFEFEEE6),
                              child: Text(
                                owner[0].toUpperCase(),
                                style: const TextStyle(
                                  color: Color(0xFF5C5945),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                owner,
                                style: const TextStyle(
                                  color: SwapifyColors.primary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const Icon(
                              Icons.chevron_right,
                              color: SwapifyColors.primary,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  Text(
                    'Available options',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 10),
                  for (final method in const ['meetup', 'delivery'])
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: methods.contains(method)
                                ? SwapifyColors.primary.withValues(alpha: .35)
                                : SwapifyColors.border,
                          ),
                          color: methods.contains(method)
                              ? const Color(0xFFFBF6F6)
                              : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              methods.contains(method)
                                  ? Icons.check_circle
                                  : Icons.radio_button_unchecked,
                              size: 20,
                              color: methods.contains(method)
                                  ? SwapifyColors.primary
                                  : SwapifyColors.muted,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    method == 'meetup'
                                        ? 'Meet nearby'
                                        : 'Send a package',
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    method == 'meetup'
                                        ? (methods.contains(method)
                                              ? 'Arrange a handover in a safe, public place.'
                                              : 'Not offered for this piece.')
                                        : (methods.contains(method)
                                              ? 'Agree on delivery. Each partner covers their own shipping.'
                                              : 'Not offered for this piece.'),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: SwapifyColors.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEDF5F0),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.verified_user_outlined,
                          color: Color(0xFF218253),
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Meet in a public place and check the piece before you swap.',
                            style: TextStyle(
                              fontSize: 12,
                              color: Color(0xFF276E3E),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_related.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'More lovely ones',
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(color: SwapifyColors.primary),
                          ),
                        ),
                        TextButton(
                          onPressed: () => Navigator.of(context).pop(),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text('See more'),
                              SizedBox(width: 4),
                              Icon(Icons.arrow_forward, size: 16),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var i = 0; i < _related.length; i++) ...[
                          if (i > 0) const SizedBox(width: 12),
                          Expanded(
                            child: _RelatedPiece(
                              item: _related[i],
                              onTap: () =>
                                  Navigator.of(context).pushReplacement(
                                    MaterialPageRoute<bool>(
                                      builder: (_) => DiscoverDetailPage(
                                        api: widget.api,
                                        item: _related[i],
                                        related: widget.related,
                                      ),
                                    ),
                                  ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: item['status'] == 'available'
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
                child: ProposeSwapButton(
                  onPressed: () async {
                    final sent = await proposeSwap(
                      context,
                      api: widget.api,
                      item: item,
                    );
                    if (sent && context.mounted) {
                      Navigator.of(context).pop(true);
                    }
                  },
                ),
              ),
            )
          : null,
    );
  }
}

class _RelatedPiece extends StatelessWidget {
  const _RelatedPiece({required this.item, required this.onTap});
  final Map<String, dynamic> item;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final url = item['image_url']?.toString() ?? '';
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: SwapifyColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 1,
              child: url.isEmpty
                  ? const ColoredBox(
                      color: Color(0xFFF0EFEC),
                      child: Icon(Icons.checkroom_outlined),
                    )
                  : Image.network(
                      url,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const ColoredBox(
                        color: Color(0xFFF0EFEC),
                        child: Icon(Icons.broken_image_outlined),
                      ),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Size ${item['size'] ?? '—'}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: SwapifyColors.muted,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item['name']?.toString() ?? 'Clothing item',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    item['owner']?.toString() ?? '',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: SwapifyColors.muted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OwnerProfile extends StatelessWidget {
  const _OwnerProfile({required this.api, required this.username});
  final ApiClient api;
  final String username;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Swapper profile')),
    body: FutureBuilder<Map<String, dynamic>>(
      future: api.request('GET', 'profiles/${Uri.encodeComponent(username)}/'),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return Center(
            child: snapshot.hasError
                ? const Text('Could not load this profile.')
                : const CircularProgressIndicator(),
          );
        }
        final profile = Profile.fromJson(snapshot.data!);
        return ListView(
          padding: const EdgeInsets.all(24),
          children: [
            CircleAvatar(
              radius: 40,
              backgroundImage:
                  profile.photoUrl != null && profile.photoUrl!.isNotEmpty
                  ? NetworkImage(profile.photoUrl!)
                  : null,
              child: profile.photoUrl == null || profile.photoUrl!.isEmpty
                  ? Text(username[0].toUpperCase())
                  : null,
            ),
            const SizedBox(height: 16),
            Center(
              child: Text(
                profile.displayName,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ),
            Center(child: Text('@${profile.username}')),
            const SizedBox(height: 24),
            Text(profile.bio.isEmpty ? 'No bio yet.' : profile.bio),
          ],
        );
      },
    ),
  );
}
