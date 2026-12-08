import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:swapify_mobile/core/api/api_client.dart';
import 'package:swapify_mobile/core/theme/app_theme.dart';
import 'package:swapify_mobile/core/widgets/app_snackbar.dart';
import 'package:swapify_mobile/features/catalog/screens/clothing_form_page.dart';

class CatalogPage extends StatefulWidget {
  const CatalogPage({
    super.key,
    required this.api,
    this.initialPublicView = false,
    this.locationLabelBuilder,
    this.onUpdateLocation,
  });

  final ApiClient api;
  final bool initialPublicView;
  final String? Function()? locationLabelBuilder;
  final VoidCallback? onUpdateLocation;

  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends State<CatalogPage> {
  static const _filters = <_WardrobeFilter>[
    _WardrobeFilter('all', 'All'),
    _WardrobeFilter('available', 'Available'),
    _WardrobeFilter('reserved', 'Requested'),
  ];

  final _scrollController = ScrollController();
  final _counts = <String, int>{};
  List<Map<String, dynamic>> _items = [];
  String _selectedFilter = 'all';
  bool _showPublicView = false;
  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = false;
  String? _error;
  int _page = 1;
  int _total = 0;
  int _loadRevision = 0;

  @override
  void initState() {
    super.initState();
    _showPublicView = widget.initialPublicView;
    _scrollController.addListener(_loadMoreWhenNearEnd);
    _loadItems();
    if (!_showPublicView) _loadStatusCounts();
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_loadMoreWhenNearEnd)
      ..dispose();
    super.dispose();
  }

  String get _endpoint => _showPublicView ? 'clothing/' : 'clothing/me/';

  String _path({int page = 1, String? status}) {
    final query = <String, String>{'page': '$page'};
    if (status != null && status != 'all') query['status'] = status;
    return '$_endpoint?${Uri(queryParameters: query).query}';
  }

  Future<void> _loadItems({bool append = false}) async {
    if (append) {
      if (_loadingMore || !_hasMore) return;
      setState(() => _loadingMore = true);
    } else {
      _loadRevision++;
      setState(() {
        _loading = true;
        _loadingMore = false;
        _error = null;
        _page = 1;
        _hasMore = false;
        _items = [];
        if (_selectedFilter == 'all') _total = 0;
      });
    }

    final revision = _loadRevision;
    final page = append ? _page + 1 : 1;
    final status = _selectedFilter == 'all' ? null : _selectedFilter;
    try {
      final response = await widget.api
          .request('GET', _path(page: page, status: status))
          .timeout(const Duration(seconds: 15));
      final results = response['results'];
      if (results is! List) {
        throw ApiException(0, 'Respons katalog tidak memiliki daftar pakaian.');
      }
      if (!mounted || revision != _loadRevision) return;
      setState(() {
        final fetched = results
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList();
        _items = append ? [..._items, ...fetched] : fetched;
        if (_selectedFilter == 'all') {
          _total = response['count'] is int
              ? response['count'] as int
              : _items.length;
        }
        _hasMore = response['next'] != null;
        _page = page;
        _error = null;
      });
    } on ApiException catch (error) {
      if (mounted && revision == _loadRevision) {
        setState(() => _error = 'HTTP ${error.status} · ${error.message}');
      }
    } catch (error) {
      if (mounted && revision == _loadRevision) {
        setState(() => _error = 'Tidak dapat memuat pakaian: $error');
      }
    } finally {
      if (mounted && revision == _loadRevision) {
        setState(() {
          _loading = false;
          _loadingMore = false;
        });
      }
    }
  }

  Future<void> _loadStatusCounts() async {
    try {
      final statuses = ['available', 'reserved', 'swapped'];
      final counts = await Future.wait(
        statuses.map((status) async {
          final response = await widget.api.request(
            'GET',
            'clothing/me/?${Uri(queryParameters: {'status': status}).query}',
          );
          return MapEntry(
            status,
            response['count'] is int ? response['count'] as int : 0,
          );
        }),
      );
      if (mounted) setState(() => _counts.addEntries(counts));
    } catch (_) {
      // Wardrobe remains usable when the summary counts cannot be loaded.
    }
  }

  void _loadMoreWhenNearEnd() {
    if (_scrollController.position.extentAfter < 400) {
      _loadItems(append: true);
    }
  }

  Future<void> _selectFilter(String value) async {
    if (_selectedFilter == value) return;
    setState(() => _selectedFilter = value);
    await _loadItems();
  }

  Future<void> _togglePublicView() async {
    setState(() {
      _showPublicView = !_showPublicView;
      _selectedFilter = 'all';
      _items = [];
    });
    await _loadItems();
    if (!_showPublicView) await _loadStatusCounts();
  }

  Future<void> _addItem() async {
    final created = await Navigator.of(context).push<Object?>(
      MaterialPageRoute(
        builder: (_) => ClothingFormPage(
          api: widget.api,
          locationLabel: widget.locationLabelBuilder?.call(),
          onEditLocation: widget.onUpdateLocation == null
              ? null
              : () => Navigator.of(context).pop('edit-location'),
        ),
      ),
    );
    if (created == 'edit-location') {
      widget.onUpdateLocation?.call();
      return;
    }
    if (created == true) {
      await _loadItems();
      await _loadStatusCounts();
    }
  }

  Future<void> _showItem(Map<String, dynamic> item) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) =>
          _ClothingDetails(item: item, isMine: !_showPublicView),
    );
    if (!mounted || action == null) return;
    if (action == 'edit') {
      final saved = await Navigator.of(context).push<Object?>(
        MaterialPageRoute(
          builder: (_) => ClothingFormPage(
            api: widget.api,
            item: item,
            locationLabel: widget.locationLabelBuilder?.call(),
            onEditLocation: widget.onUpdateLocation == null
                ? null
                : () => Navigator.of(context).pop('edit-location'),
          ),
        ),
      );
      if (saved == 'edit-location') {
        widget.onUpdateLocation?.call();
        return;
      }
      if (saved == true) {
        await _loadItems();
        await _loadStatusCounts();
      }
    } else if (action == 'delete') {
      await _deleteItem(item);
    }
  }

  Future<void> _deleteItem(Map<String, dynamic> item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this item?'),
        content: const Text('This listing will be removed from your wardrobe.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: SwapifyColors.primary,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await widget.api.request('DELETE', 'clothing/${item['uuid']}/');
      if (!mounted) return;
      showAppMessage(
        context,
        'Item deleted from your wardrobe.',
        kind: AppMessageKind.success,
      );
      await _loadItems();
      await _loadStatusCounts();
    } on ApiException catch (error) {
      if (mounted) {
        showAppMessage(
          context,
          'Could not delete item · ${error.message}',
          kind: AppMessageKind.error,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 390),
        child: Scaffold(
          backgroundColor: Colors.white,
          floatingActionButton: _showPublicView
              ? null
              : FloatingActionButton(
                  onPressed: _addItem,
                  tooltip: 'Add a clothing item',
                  backgroundColor: SwapifyColors.primary,
                  foregroundColor: Colors.white,
                  child: const Icon(Icons.add, size: 30),
                ),
          floatingActionButtonLocation:
              FloatingActionButtonLocation.centerFloat,
          body: SafeArea(
            child: RefreshIndicator(
              onRefresh: () async {
                await _loadItems();
                if (!_showPublicView) await _loadStatusCounts();
              },
              child: CustomScrollView(
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(child: _header(theme)),
                  SliverToBoxAdapter(child: _filterBar()),
                  if (_loading && _items.isEmpty)
                    const SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (_error != null && _items.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: _errorState(theme),
                    )
                  else if (_items.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: _emptyState(theme),
                    )
                  else ...[
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                      sliver: SliverLayoutBuilder(
                        builder: (context, constraints) {
                          final width = constraints.crossAxisExtent;
                          final columns = width >= 1000
                              ? 4
                              : width >= 650
                              ? 3
                              : 2;
                          return SliverGrid.builder(
                            itemCount: _items.length,
                            gridDelegate:
                                SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: columns,
                                  crossAxisSpacing: 10,
                                  mainAxisSpacing: 12,
                                  mainAxisExtent: width >= 650 ? 350 : 232,
                                ),
                            itemBuilder: (context, index) => _ClothingCard(
                              item: _items[index],
                              onTap: () => _showItem(_items[index]),
                            ),
                          );
                        },
                      ),
                    ),
                    if (_error != null)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Could not load more items: $_error',
                                  style: theme.textTheme.bodySmall,
                                ),
                              ),
                              TextButton(
                                onPressed: () => _loadItems(append: true),
                                child: const Text('Retry'),
                              ),
                            ],
                          ),
                        ),
                      )
                    else if (_loadingMore)
                      const SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.only(bottom: 100),
                          child: Center(child: CircularProgressIndicator()),
                        ),
                      )
                    else if (_hasMore)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 100),
                          child: Center(
                            child: TextButton(
                              onPressed: () => _loadItems(append: true),
                              child: const Text('Load more'),
                            ),
                          ),
                        ),
                      )
                    else
                      const SliverToBoxAdapter(child: SizedBox(height: 96)),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _header(ThemeData theme) => Container(
    padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
    decoration: const BoxDecoration(
      color: SwapifyColors.primary,
      borderRadius: BorderRadius.vertical(bottom: Radius.circular(22)),
    ),
    child: Stack(
      children: [
        Positioned(
          right: -12,
          top: 42,
          width: 86,
          height: 104,
          child: IgnorePointer(
            child: SvgPicture.asset(
              'assets/images/onboarding/mascot.svg',
              fit: BoxFit.contain,
            ),
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _showPublicView ? 'Discover' : 'My Wardrobe',
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: Colors.white,
                          fontSize: 24,
                          height: 1.15,
                        ),
                      ),
                      const SizedBox(height: 4),
                      SizedBox(
                        width: 190,
                        child: Text(
                          'Thoughtfully listed. Ready for their next chapter.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: Colors.white.withValues(alpha: .82),
                            fontSize: 10,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                TextButton.icon(
                  onPressed: _togglePublicView,
                  icon: Icon(
                    _showPublicView
                        ? Icons.checkroom_outlined
                        : Icons.visibility_outlined,
                    size: 12,
                  ),
                  label: Text(_showPublicView ? 'My wardrobe' : 'Public view'),
                  style: TextButton.styleFrom(
                    foregroundColor: SwapifyColors.primary,
                    backgroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    textStyle: const TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            if (!_showPublicView) ...[const SizedBox(height: 12), _summary()],
          ],
        ),
      ],
    ),
  );

  Widget _summary() => Row(
    children: [
      Expanded(
        child: _StatCard(value: _countLabel(_total), label: 'Listed'),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: _StatCard(
          value: _countLabel(_counts['reserved']),
          label: 'Requested',
          color: const Color(0xFFF6F3E9),
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: _StatCard(
          value: _countLabel(_counts['swapped']),
          label: 'Swapped',
          color: const Color(0xFFEDF5F0),
          valueColor: const Color(0xFF218253),
        ),
      ),
    ],
  );

  String _countLabel(int? value) => value?.toString() ?? '—';

  Widget _filterBar() => _showPublicView
      ? const SizedBox(height: 8)
      : SizedBox(
          height: 48,
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 4),
            scrollDirection: Axis.horizontal,
            itemCount: _filters.length,
            separatorBuilder: (_, _) => const SizedBox(width: 6),
            itemBuilder: (context, index) {
              final filter = _filters[index];
              final selected = _selectedFilter == filter.value;
              final count = _showPublicView
                  ? null
                  : filter.value == 'all'
                  ? _total
                  : _counts[filter.value];
              final label = count == null
                  ? filter.label
                  : '${filter.label} ($count)';
              return ChoiceChip(
                selected: selected,
                label: Text(label),
                onSelected: (_) => _selectFilter(filter.value),
                showCheckmark: false,
                labelStyle: TextStyle(
                  color: selected ? Colors.white : SwapifyColors.muted,
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
                backgroundColor: Colors.white,
                selectedColor: SwapifyColors.primary,
                side: BorderSide(
                  color: selected
                      ? SwapifyColors.primary
                      : SwapifyColors.border,
                ),
                shape: const StadiumBorder(),
                visualDensity: VisualDensity.compact,
              );
            },
          ),
        );

  Widget _emptyState(ThemeData theme) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            _showPublicView ? Icons.search_off : Icons.checkroom_outlined,
            size: 42,
            color: SwapifyColors.muted,
          ),
          const SizedBox(height: 12),
          Text(
            _selectedFilter == 'all'
                ? (_showPublicView
                      ? 'No pieces to discover yet'
                      : 'Your wardrobe is empty')
                : 'No ${_filters.firstWhere((filter) => filter.value == _selectedFilter).label.toLowerCase()} pieces',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 6),
          Text(
            _showPublicView
                ? 'Check back soon for new pieces.'
                : 'Add a piece you are ready to swap.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium,
          ),
          if (!_showPublicView) ...[
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: _addItem,
              icon: const Icon(Icons.add),
              label: const Text('Add item'),
            ),
          ],
        ],
      ),
    ),
  );

  Widget _errorState(ThemeData theme) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.cloud_off_outlined,
            color: theme.colorScheme.error,
            size: 40,
          ),
          const SizedBox(height: 12),
          Text(
            'Could not load your wardrobe',
            style: theme.textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(
            _error!,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: _loadItems,
            icon: const Icon(Icons.refresh),
            label: const Text('Try again'),
          ),
        ],
      ),
    ),
  );
}

class _WardrobeFilter {
  const _WardrobeFilter(this.value, this.label);
  final String value;
  final String label;
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.value,
    required this.label,
    this.color = const Color(0xFFFCFAFA),
    this.valueColor = SwapifyColors.text,
  });

  final String value;
  final String label;
  final Color color;
  final Color valueColor;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
    decoration: BoxDecoration(
      color: color,
      border: Border.all(color: SwapifyColors.border),
      borderRadius: BorderRadius.circular(11),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: TextStyle(
            fontFamily: 'Fraunces',
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: valueColor,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(fontSize: 10, color: SwapifyColors.muted),
        ),
      ],
    ),
  );
}

class _ClothingCard extends StatelessWidget {
  const _ClothingCard({required this.item, required this.onTap});

  final Map<String, dynamic> item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final status = item['status']?.toString() ?? 'available';
    final statusColor = switch (status) {
      'reserved' => SwapifyColors.secondary,
      'swapped' => const Color(0xFF218253),
      _ => const Color(0xFF218253),
    };
    final condition = _conditionLabel(item['condition']?.toString());
    final imageUrl = item['image_url']?.toString() ?? '';
    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: 1,
      shadowColor: Colors.black12,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: SwapifyColors.border),
      ),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 11,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(
                    color: const Color(0xFFF0EFEC),
                    child: imageUrl.isEmpty
                        ? const Icon(
                            Icons.checkroom_outlined,
                            size: 44,
                            color: SwapifyColors.muted,
                          )
                        : Image.network(
                            imageUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const Icon(
                              Icons.checkroom_outlined,
                              size: 44,
                              color: SwapifyColors.muted,
                            ),
                          ),
                  ),
                  Positioned(
                    top: 8,
                    left: 8,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .94),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        child: Text(
                          condition,
                          style: const TextStyle(
                            fontSize: 9,
                            color: SwapifyColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 10,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(9, 7, 9, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: statusColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            _statusLabel(status),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 9,
                              color: statusColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${_categoryLabel(item['type']?.toString())} · Size ${item['size'] ?? '—'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 9,
                        color: SwapifyColors.muted,
                      ),
                    ),
                    const SizedBox(height: 3),
                    _distanceLabel(item) == null
                        ? const SizedBox(height: 1)
                        : Row(
                            children: [
                              const Icon(
                                Icons.location_on_outlined,
                                size: 9,
                                color: SwapifyColors.muted,
                              ),
                              const SizedBox(width: 2),
                              Expanded(
                                child: Text(
                                  _distanceLabel(item)!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 8,
                                    color: SwapifyColors.muted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                    Expanded(
                      child: Text(
                        item['name']?.toString() ?? 'Untitled item',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          height: 1.2,
                        ),
                      ),
                    ),
                    SizedBox(
                      height: 30,
                      width: double.infinity,
                      child: status == 'reserved'
                          ? FilledButton(
                              onPressed: onTap,
                              style: FilledButton.styleFrom(
                                padding: EdgeInsets.zero,
                                minimumSize: Size.zero,
                                backgroundColor: SwapifyColors.secondary,
                                foregroundColor: Colors.white,
                                shape: const StadiumBorder(),
                                textStyle: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              child: const Text('View request'),
                            )
                          : OutlinedButton(
                              onPressed: onTap,
                              style: OutlinedButton.styleFrom(
                                padding: EdgeInsets.zero,
                                minimumSize: Size.zero,
                                side: const BorderSide(
                                  color: SwapifyColors.border,
                                ),
                                shape: const StadiumBorder(),
                                foregroundColor: SwapifyColors.primary,
                                textStyle: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              child: const Text('View detail'),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ClothingDetails extends StatelessWidget {
  const _ClothingDetails({required this.item, required this.isMine});
  final Map<String, dynamic> item;
  final bool isMine;

  @override
  Widget build(BuildContext context) {
    final imageUrls = (item['image_urls'] as List? ?? const [])
        .whereType<String>()
        .toList();
    final imageUrl = item['image_url']?.toString() ?? '';
    if (imageUrls.isEmpty && imageUrl.isNotEmpty) imageUrls.add(imageUrl);
    final methods = (item['exchange_methods'] as List? ?? const [])
        .map((method) => method == 'meetup' ? 'Meet nearby' : 'Send a package')
        .join(' · ');
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: AspectRatio(
                aspectRatio: 1.2,
                child: imageUrl.isEmpty
                    ? const ColoredBox(
                        color: Color(0xFFF0EFEC),
                        child: Icon(Icons.checkroom_outlined, size: 56),
                      )
                    : Image.network(
                        imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const ColoredBox(
                          color: Color(0xFFF0EFEC),
                          child: Icon(Icons.checkroom_outlined, size: 56),
                        ),
                      ),
              ),
            ),
            if (imageUrls.length > 1) ...[
              const SizedBox(height: 8),
              SizedBox(
                height: 64,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: imageUrls.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) => ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      imageUrls[index],
                      width: 64,
                      height: 64,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            Text(
              item['name']?.toString() ?? 'Clothing item',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              '${_titleCase(item['type']?.toString() ?? 'Other')} · Size ${item['size'] ?? '—'} · ${_conditionLabel(item['condition']?.toString())}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            Text(
              item['description']?.toString() ?? '',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            const SizedBox(height: 16),
            Text(
              'Swapping methods',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 4),
            Text(
              methods.isEmpty ? 'No methods listed' : methods,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            if (isMine && item['status'] == 'available') ...[
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => Navigator.pop(context, 'delete'),
                      icon: const Icon(Icons.delete_outline),
                      label: const Text('Delete'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => Navigator.pop(context, 'edit'),
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Edit item'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

String _statusLabel(String status) => switch (status) {
  'reserved' => 'Requested',
  'swapped' => 'Swapped',
  _ => 'Available',
};

String _conditionLabel(String? condition) => switch (condition) {
  'new' => 'New',
  'like_new' => 'Like new',
  'good' => 'Good',
  'fair' => 'Well loved',
  _ => 'Pre-loved',
};

String _categoryLabel(String? type) => switch (type) {
  'top' => 'Tops',
  'bottom' => 'Bottoms',
  'dress' => 'Dresses',
  'outerwear' => 'Outerwear',
  'footwear' => 'Shoes',
  'bag' => 'Bags',
  'accessory' => 'Accessories',
  _ => 'Other',
};

String? _distanceLabel(Map<String, dynamic> item) {
  final label = item['distance_label']?.toString();
  if (label != null && label.trim().isNotEmpty) return label;
  final distance = item['distance_km'];
  if (distance is num) return '${distance.toStringAsFixed(1)} km away';
  return null;
}

String _titleCase(String value) => value
    .split('_')
    .map(
      (word) =>
          word.isEmpty ? word : '${word[0].toUpperCase()}${word.substring(1)}',
    )
    .join(' ');
