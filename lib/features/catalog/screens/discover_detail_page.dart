import 'package:flutter/material.dart';
import 'package:swapify_mobile/core/api/api_client.dart';
import 'package:swapify_mobile/core/theme/app_theme.dart';
import 'package:swapify_mobile/features/swaps/widgets/propose_swap_sheet.dart';

class DiscoverDetailPage extends StatefulWidget {
  const DiscoverDetailPage({super.key, required this.api, required this.item});

  final ApiClient api;
  final Map<String, dynamic> item;

  @override
  State<DiscoverDetailPage> createState() => _DiscoverDetailPageState();
}

class _DiscoverDetailPageState extends State<DiscoverDetailPage> {
  int _imageIndex = 0;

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
                if (images.isNotEmpty)
                  Positioned(
                    right: 16,
                    bottom: 16,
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
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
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
                          Chip(
                            label: Text(label),
                            visualDensity: VisualDensity.compact,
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
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFAF3F3),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(child: Text(owner[0].toUpperCase())),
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
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  Text(
                    'Available options',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 10),
                  if (methods.isEmpty)
                    const Text('No methods listed')
                  else
                    for (final method in methods)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            border: Border.all(color: SwapifyColors.border),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                method == 'meetup'
                                    ? Icons.location_on_outlined
                                    : Icons.local_shipping_outlined,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  method == 'meetup'
                                      ? 'Meet nearby'
                                      : 'Send a package',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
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
                  onPressed: () =>
                      proposeSwap(context, api: widget.api, item: item),
                ),
              ),
            )
          : null,
    );
  }
}
