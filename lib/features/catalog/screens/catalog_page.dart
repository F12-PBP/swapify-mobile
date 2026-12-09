import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:swapify_mobile/core/api/api_client.dart';
import 'package:swapify_mobile/core/theme/app_theme.dart';
import 'package:swapify_mobile/core/widgets/app_snackbar.dart';
import 'package:swapify_mobile/core/widgets/swapy/mascot_motion.dart';
import 'package:swapify_mobile/features/catalog/screens/clothing_form_page.dart';
import 'package:swapify_mobile/features/catalog/screens/discover_detail_page.dart';
import 'package:swapify_mobile/features/catalog/screens/clothing_success_page.dart';
import 'package:swapify_mobile/features/swaps/widgets/propose_swap_sheet.dart';

class CatalogPage extends StatefulWidget {
  const CatalogPage({
    super.key,
    required this.api,
    this.initialPublicView = false,
    this.locationLabelBuilder,
    this.onUpdateLocation,
    this.onSwapProposed,
    this.onViewWardrobe,
    this.onBack,
    this.onOpenProfile,
    this.profileNameBuilder,
    this.profilePhotoBuilder,
    this.showViewToggle = true,
  });

  final ApiClient api;
  final bool initialPublicView;
  final String? Function()? locationLabelBuilder;
  final VoidCallback? onUpdateLocation;
  final VoidCallback? onSwapProposed;
  final VoidCallback? onViewWardrobe;
  final VoidCallback? onBack;
  final VoidCallback? onOpenProfile;
  final String? Function()? profileNameBuilder;
  final String? Function()? profilePhotoBuilder;
  final bool showViewToggle;

  @override
  State<CatalogPage> createState() => CatalogPageState();
}

class CatalogPageState extends State<CatalogPage> {
  static const _filters = <_WardrobeFilter>[
    _WardrobeFilter('all', 'All'),
    _WardrobeFilter('available', 'Available'),
    _WardrobeFilter('reserved', 'Requested'),
  ];

  final _scrollController = ScrollController();
  final _searchController = TextEditingController();
  final _bannerController = PageController(initialPage: 3000);
  Timer? _bannerTimer;
  Timer? _searchTimer;
  int _bannerIndex = 0;
  bool _bannerDragging = false;
  String _category = '';
  String _size = '';
  String _condition = '';
  String _distance = '';
  String _sort = 'recommended';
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
    _bannerTimer = Timer.periodic(const Duration(seconds: 6), (_) {
      if (!mounted ||
          !_showPublicView ||
          !_bannerController.hasClients ||
          _bannerDragging ||
          MediaQuery.disableAnimationsOf(context)) {
        return;
      }
      _bannerController.animateToPage(
        (_bannerController.page?.round() ?? 3000) + 1,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    });
    _scrollController.addListener(_loadMoreWhenNearEnd);
    _loadItems();
    if (!_showPublicView) _loadStatusCounts();
  }

  @override
  void dispose() {
    _scrollController
      ..removeListener(_loadMoreWhenNearEnd)
      ..dispose();
    _bannerTimer?.cancel();
    _searchTimer?.cancel();
    _bannerController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  String get _endpoint => _showPublicView ? 'clothing/' : 'clothing/me/';

  String _path({int page = 1, String? status}) {
    final query = <String, String>{'page': '$page'};
    if (!_showPublicView && status != null && status != 'all') {
      query['status'] = status;
    }
    if (_showPublicView) {
      if (_searchController.text.trim().isNotEmpty) {
        query['search'] = _searchController.text.trim();
      }
      if (_category.isNotEmpty) query['type'] = _category;
      if (_size.isNotEmpty) query['size'] = _size;
      if (_condition.isNotEmpty) query['condition'] = _condition;
      if (_distance.isNotEmpty) query['distance'] = _distance;
      query['sort'] = _sort;
    }
    return '$_endpoint?${Uri(queryParameters: query).query}';
  }

  Future<void> _loadItems({
    bool append = false,
    bool preserveItems = false,
  }) async {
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
        if (!preserveItems) _items = [];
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

  Future<void> openAddItem() => _addItem();

  Future<void> _addItem() async {
    final created = await Navigator.of(
      context,
    ).push<Object?>(clothingFormRoute<Object?>(context, (_) => _newItemForm()));
    if (created == 'edit-location') {
      widget.onUpdateLocation?.call();
    }
  }

  ClothingFormPage _newItemForm({bool waitingForRouteResult = true}) =>
      ClothingFormPage(
        api: widget.api,
        locationLabel: widget.locationLabelBuilder?.call(),
        onEditLocation: widget.onUpdateLocation == null
            ? null
            : waitingForRouteResult
            ? () => Navigator.of(context).pop('edit-location')
            : () {
                Navigator.of(context).pop();
                widget.onUpdateLocation?.call();
              },
        onItemCreated: _showCreateSuccess,
      );

  void _showCreateSuccess() {
    Navigator.of(context).pushReplacement<Object?, Object?>(
      MaterialPageRoute<Object?>(
        builder: (_) => ClothingSuccessPage(
          locationLabel: widget.locationLabelBuilder?.call(),
          onViewWardrobe: () async {
            await _loadItems();
            await _loadStatusCounts();
            if (mounted) {
              Navigator.of(context).pop();
              widget.onViewWardrobe?.call();
            }
          },
          onListAnother: () {
            Navigator.of(context).pushReplacement<Object?, Object?>(
              MaterialPageRoute<Object?>(
                builder: (_) => _newItemForm(waitingForRouteResult: false),
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _showItem(Map<String, dynamic> item) async {
    if (_showPublicView) {
      final proposed = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) =>
              DiscoverDetailPage(api: widget.api, item: item, related: _items),
        ),
      );
      if (proposed == true && mounted) widget.onSwapProposed?.call();
      return;
    }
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
    } else if (action == 'swap') {
      final proposed = await proposeSwap(context, api: widget.api, item: item);
      if (proposed && mounted) widget.onSwapProposed?.call();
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
          floatingActionButton: _showPublicView || _items.isEmpty
              ? null
              : FloatingActionButton(
                  onPressed: _addItem,
                  tooltip: 'Add a clothing item',
                  backgroundColor: SwapifyColors.primary,
                  foregroundColor: Colors.white,
                  shape: const CircleBorder(),
                  child: const Icon(Icons.add, size: 30),
                ),
          floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
          body: SafeArea(
            top: false,
            child: RefreshIndicator(
              onRefresh: () async {
                await _loadItems();
                if (!_showPublicView) await _loadStatusCounts();
              },
              child: CustomScrollView(
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  if (_showPublicView)
                    SliverPersistentHeader(
                      pinned: true,
                      delegate: _PinnedDiscoverHeader(
                        height: _statusBarInset + 136,
                        child: _header(theme),
                      ),
                    )
                  else
                    SliverToBoxAdapter(child: _header(theme)),
                  if (_showPublicView && _searchController.text.trim().isEmpty)
                    SliverToBoxAdapter(child: _discoverHero()),
                  if (_showPublicView && _searchController.text.trim().isEmpty)
                    SliverToBoxAdapter(child: _discoverFilters())
                  else if (!_showPublicView)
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
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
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
                                  crossAxisSpacing: 16,
                                  mainAxisSpacing: 12,
                                  mainAxisExtent: _showPublicView
                                      ? 305
                                      : (width < 360 ? 320 : 350),
                                ),
                            itemBuilder: (context, index) => _ClothingCard(
                              item: _items[index],
                              isPublic: _showPublicView,
                              onTap: () => _showItem(_items[index]),
                            ),
                          );
                        },
                      ),
                    ),
                    if (_showPublicView && !_hasMore)
                      SliverToBoxAdapter(child: _discoverListCallout()),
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

  Widget _header(ThemeData theme) {
    if (_showPublicView) return _discoverHeader();
    return Container(
      padding: EdgeInsets.fromLTRB(20, _statusBarInset + 12, 20, 20),
      decoration: const BoxDecoration(
        color: SwapifyColors.primary,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            right: -71,
            top: -50,
            width: 200,
            height: 200,
            child: const DecoratedBox(
              decoration: BoxDecoration(
                color: Color(0xFF5D1116),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Positioned(
            right: 1,
            top: -3,
            width: 134.4,
            height: 159.04,
            child: IgnorePointer(
              child: MascotMotion(
                style: MascotMotionStyle.float,
                child: Image.asset(
                  'assets/images/onboarding/mascot_shopping_haul.png',
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.showViewToggle || widget.onBack != null)
                Tooltip(
                  message: widget.onBack != null
                      ? 'Back to profile'
                      : _showPublicView
                      ? 'Return to my wardrobe'
                      : 'Discover pieces',
                  child: Material(
                    color: const Color(0xFF8C343B),
                    shape: const CircleBorder(),
                    child: InkWell(
                      onTap: widget.onBack ?? _togglePublicView,
                      customBorder: const CircleBorder(),
                      child: const SizedBox.square(
                        dimension: 40,
                        child: Center(
                          child: Icon(
                            Icons.chevron_left,
                            color: Colors.white,
                            size: 26,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              const SizedBox(height: 20),
              Text(
                _showPublicView ? 'Discover' : 'My Wardrobe',
                style: theme.textTheme.headlineSmall?.copyWith(
                  color: Colors.white,
                  fontSize: 29,
                  height: 1.15,
                ),
              ),
              if (!_showPublicView) ...[const SizedBox(height: 20), _summary()],
            ],
          ),
        ],
      ),
    );
  }

  double get _statusBarInset => MediaQuery.paddingOf(context).top;

  Widget _discoverHeader() {
    final location = widget.locationLabelBuilder?.call();
    final name = widget.profileNameBuilder?.call() ?? '';
    final photo = widget.profilePhotoBuilder?.call();
    return Container(
      padding: EdgeInsets.fromLTRB(20, _statusBarInset + 12, 20, 20),
      decoration: const BoxDecoration(
        color: SwapifyColors.primary,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Material(
                color: Colors.white.withValues(alpha: .13),
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: widget.onUpdateLocation,
                  child: const SizedBox.square(
                    dimension: 40,
                    child: Icon(
                      Icons.location_on_outlined,
                      color: Colors.white,
                      size: 21,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: InkWell(
                  onTap: widget.onUpdateLocation,
                  borderRadius: BorderRadius.circular(8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              location?.isNotEmpty == true
                                  ? location!
                                  : 'Your location',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          if (widget.onUpdateLocation != null)
                            const Icon(
                              Icons.keyboard_arrow_down,
                              size: 18,
                              color: Colors.white,
                            ),
                        ],
                      ),
                      const Text(
                        'Discover near you',
                        style: TextStyle(
                          color: Color(0xFFE7C8CA),
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (widget.onOpenProfile != null)
                Material(
                  color: const Color(0xFFF8E8E8),
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: widget.onOpenProfile,
                    child: CircleAvatar(
                      radius: 20,
                      backgroundColor: const Color(0xFFF8E8E8),
                      backgroundImage: photo != null && photo.isNotEmpty
                          ? NetworkImage(photo)
                          : null,
                      child: photo == null || photo.isEmpty
                          ? Text(
                              name.isEmpty ? '•' : name[0].toUpperCase(),
                              style: const TextStyle(
                                fontFamily: 'Fraunces',
                                fontWeight: FontWeight.bold,
                                color: SwapifyColors.primary,
                              ),
                            )
                          : null,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  onTapOutside: (_) =>
                      FocusManager.instance.primaryFocus?.unfocus(),
                  onChanged: (_) {
                    setState(() {});
                    _searchTimer?.cancel();
                    _searchTimer = Timer(
                      const Duration(milliseconds: 350),
                      _loadItems,
                    );
                  },
                  textInputAction: TextInputAction.search,
                  onSubmitted: (_) => _loadItems(),
                  decoration: InputDecoration(
                    hintText: 'Find your next favourite...',
                    hintStyle: const TextStyle(
                      fontSize: 13,
                      color: SwapifyColors.muted,
                    ),
                    prefixIcon: const Icon(Icons.search, size: 20),
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              if (_searchController.text.trim().isEmpty) ...[
                const SizedBox(width: 10),
                Material(
                  color: const Color(0xFFF5C45E),
                  shape: const CircleBorder(),
                  child: IconButton(
                    onPressed: _showDiscoverFilters,
                    icon: const Icon(Icons.tune),
                    tooltip: 'Filter finds',
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _discoverHero() {
    const slides = [
      (
        'Your next favourite.',
        'Already out there.',
        'Swap the pieces you no longer reach for. No price tags attached.',
        Color(0xFF9E9766),
        Color(0xFFF4CE87),
      ),
      (
        'Make room for',
        'something lovely.',
        'Give your pre-loved pieces a new story with someone nearby.',
        Color(0xFF73141D),
        Color(0xFFF4CE87),
      ),
      (
        'Good clothes.',
        'Better together.',
        'Find a piece you love and make a thoughtful swap.',
        Color(0xFFDAB56C),
        Color(0xFF73141D),
      ),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 20, 0, 12),
      child: Column(
        children: [
          SizedBox(
            height: 156,
            child: Listener(
              onPointerDown: (_) => _bannerDragging = true,
              onPointerUp: (_) => _bannerDragging = false,
              onPointerCancel: (_) => _bannerDragging = false,
              child: PageView.builder(
                scrollBehavior: const MaterialScrollBehavior().copyWith(
                  dragDevices: {
                    PointerDeviceKind.touch,
                    PointerDeviceKind.mouse,
                    PointerDeviceKind.trackpad,
                    PointerDeviceKind.stylus,
                  },
                ),
                controller: _bannerController,
                onPageChanged: (value) =>
                    setState(() => _bannerIndex = value % slides.length),
                itemBuilder: (context, index) {
                  index %= slides.length;
                  final slide = slides[index];
                  return Container(
                    margin: const EdgeInsets.symmetric(horizontal: 20),
                    width: double.infinity,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: slide.$4,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Stack(
                      children: [
                        Positioned(
                          right: -25,
                          top: 19,
                          child: Container(
                            width: 150,
                            height: 150,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white.withValues(alpha: .10),
                            ),
                          ),
                        ),
                        Positioned(
                          right: index == 1 ? 8 : 4,
                          bottom: index == 2 ? -10 : -3,
                          child: MascotMotion(
                            style: index == 2
                                ? MascotMotionStyle.hop
                                : MascotMotionStyle.float,
                            delay: Duration(milliseconds: index * 450),
                            child: index == 0
                                ? SvgPicture.asset(
                                    'assets/images/discover/hero_mascot.svg',
                                    height: 132,
                                  )
                                : Image.asset(
                                    index == 1
                                        ? 'assets/images/onboarding/mascot_shopping_haul.png'
                                        : 'assets/images/onboarding/goodies_mascot.png',
                                    height: index == 1 ? 132 : 144,
                                    fit: BoxFit.contain,
                                  ),
                          ),
                        ),
                        Positioned(
                          left: 16,
                          top: 16,
                          bottom: 16,
                          right: 125,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: SizedBox(
                              width: 202,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    slide.$1,
                                    maxLines: 1,
                                    softWrap: false,
                                    style: const TextStyle(
                                      fontFamily: 'Fraunces',
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                      height: 1.3,
                                    ),
                                  ),
                                  Text(
                                    slide.$2,
                                    maxLines: 1,
                                    softWrap: false,
                                    style: TextStyle(
                                      fontFamily: 'Fraunces',
                                      fontSize: 20,
                                      fontWeight: FontWeight.bold,
                                      fontStyle: FontStyle.italic,
                                      color: slide.$5,
                                      height: 1.3,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    slide.$3,
                                    style: const TextStyle(
                                      fontSize: 10,
                                      color: Color(0xFFEFEEE6),
                                      height: 1.2,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < slides.length; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    width: i == _bannerIndex ? 18 : 6,
                    height: 6,
                    decoration: BoxDecoration(
                      color: i == _bannerIndex
                          ? const Color(0xFF9E9766)
                          : const Color(0xFFD8D1D1),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _discoverListCallout() => Padding(
    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
    child: Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: const Color(0xFFFBE8C6),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -8,
            bottom: -4,
            child: MascotMotion(
              style: MascotMotionStyle.float,
              delay: const Duration(milliseconds: 600),
              child: SvgPicture.asset(
                'assets/images/discover/list_mascot.svg',
                height: 135,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: SizedBox(
              width: 196,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Something sitting in your wardrobe?',
                    style: TextStyle(
                      fontFamily: 'Fraunces',
                      fontSize: 20,
                      height: 1.4,
                      fontWeight: FontWeight.bold,
                      color: SwapifyColors.primary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'It could be exactly what someone else is looking for.',
                    style: TextStyle(fontSize: 12),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _addItem,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF9E9766),
                    ),
                    icon: const Icon(Icons.add, size: 16),
                    label: const Text('List an item'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Widget _discoverFilters() {
    const categories = <(String, String, String?, Color, Color)>[
      ('', 'All', null, Color(0xFFF9E6E6), Color(0xFF73141D)),
      ('top', 'Tops', 'tops', Color(0xFFF9E6E6), Color(0xFFAE656B)),
      (
        'outerwear',
        'Outerwear',
        'outerwear',
        Color(0xFFFCEDD1),
        Color(0xFFB38B42),
      ),
      ('bottom', 'Bottoms', 'bottoms', Color(0xFFEFEEE6), Color(0xFF8D8966)),
      ('dress', 'Dresses', 'dresses', Color(0xFFE0F2EA), Color(0xFF63A487)),
      ('footwear', 'Shoes', 'shoes', Color(0xFFF9E6E6), Color(0xFFAE656B)),
      ('bag', 'Bags', 'bags', Color(0xFFFCEDD1), Color(0xFFB38B42)),
      (
        'accessory',
        'Accessories',
        'accessories',
        Color(0xFFEFEEE6),
        Color(0xFF8D8966),
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
          child: Text(
            'Good finds. Great new beginnings.',
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(color: SwapifyColors.primary),
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 20),
          child: Text('Someone else’s once-loved. Your soon-to-be favourite.'),
        ),
        SizedBox(
          height: 106,
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            scrollDirection: Axis.horizontal,
            itemCount: categories.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, i) {
              final category = categories[i];
              final selected = _category == category.$1;
              return SizedBox(
                width: 64,
                child: Column(
                  children: [
                    Material(
                      color: selected ? SwapifyColors.primary : category.$4,
                      shape: const CircleBorder(),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () {
                          setState(() => _category = category.$1);
                          _loadItems(preserveItems: true);
                        },
                        child: SizedBox.square(
                          dimension: 52,
                          child: Center(
                            child: category.$3 == null
                                ? Icon(
                                    Icons.grid_view,
                                    size: 23,
                                    color: selected
                                        ? Colors.white
                                        : category.$5,
                                  )
                                : SvgPicture.asset(
                                    'assets/images/onboarding/${category.$3}.svg',
                                    width: 24,
                                    height: 24,
                                    colorFilter: ColorFilter.mode(
                                      selected ? Colors.white : category.$5,
                                      BlendMode.srcIn,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      category.$2,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        color: selected
                            ? SwapifyColors.primary
                            : SwapifyColors.muted,
                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  '$_total lovely finds',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Sort finds',
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: const BorderSide(color: SwapifyColors.border),
                ),
                color: Colors.white,
                offset: const Offset(0, 36),
                onSelected: (value) {
                  setState(() => _sort = value);
                  _loadItems();
                },
                itemBuilder: (context) => [
                  for (final option in [
                    ('recommended', 'Recommended'),
                    ('newest', 'Newest'),
                  ])
                    PopupMenuItem(
                      value: option.$1,
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              option.$2,
                              style: TextStyle(
                                fontSize: 13,
                                color: option.$1 == _sort
                                    ? SwapifyColors.primary
                                    : SwapifyColors.text,
                              ),
                            ),
                          ),
                          if (option.$1 == _sort)
                            const Icon(
                              Icons.check,
                              size: 18,
                              color: SwapifyColors.primary,
                            ),
                        ],
                      ),
                    ),
                ],
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Sort: ',
                        style: TextStyle(
                          fontSize: 11,
                          color: SwapifyColors.muted,
                        ),
                      ),
                      Text(
                        _sort == 'newest' ? 'Newest' : 'Recommended',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Icon(Icons.keyboard_arrow_down, size: 18),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _showDiscoverFilters() async {
    var size = _size;
    var condition = _condition;
    var distance = _distance;
    final applied = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => StatefulBuilder(
        builder: (context, update) {
          Widget choices(
            String title,
            String selected,
            List<(String, String)> values,
            ValueChanged<String> change,
          ) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final value in values)
                    ChoiceChip(
                      label: Text(value.$2),
                      selected: selected == value.$1,
                      showCheckmark: false,
                      shape: const StadiumBorder(),
                      backgroundColor: Colors.white,
                      selectedColor: SwapifyColors.primary,
                      side: BorderSide(
                        color: selected == value.$1
                            ? SwapifyColors.primary
                            : const Color(0xFFB8A9AA),
                      ),
                      labelStyle: TextStyle(
                        color: selected == value.$1
                            ? Colors.white
                            : SwapifyColors.muted,
                        fontSize: 14,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 5,
                      ),
                      onSelected: (_) => update(() => change(value.$1)),
                    ),
                ],
              ),
              const SizedBox(height: 16),
            ],
          );
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'A little more your style.',
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(color: SwapifyColors.primary),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        tooltip: 'Close',
                        style: IconButton.styleFrom(
                          backgroundColor: const Color(0xFFF5F2F2),
                        ),
                        icon: const Icon(Icons.close, size: 20),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text('Narrow down your next favourite.'),
                  const SizedBox(height: 24),
                  choices('Size', size, [
                    ('', 'All sizes'),
                    ('XS', 'XS'),
                    ('S', 'S'),
                    ('M', 'M'),
                    ('L', 'L'),
                    ('XL', 'XL'),
                    ('XXL', 'XXL'),
                  ], (v) => size = v),
                  choices('Condition', condition, [
                    ('', 'All conditions'),
                    ('new', 'New'),
                    ('like_new', 'Like new'),
                    ('good', 'Good'),
                    ('fair', 'Well loved'),
                  ], (v) => condition = v),
                  choices('Distance', distance, [
                    ('', 'Any distance'),
                    ('5', '< 5 km'),
                    ('10', '< 10 km'),
                    ('25', '< 25 km'),
                    ('50', '< 50 km'),
                  ], (v) => distance = v),
                  FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: const Text('Show matching finds'),
                  ),
                  TextButton(
                    onPressed: () => update(() {
                      size = '';
                      condition = '';
                      distance = '';
                    }),
                    child: const Text('Reset filters'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    if (applied == true && mounted) {
      setState(() {
        _size = size;
        _condition = condition;
        _distance = distance;
      });
      await _loadItems();
    }
  }

  Widget _summary() => Row(
    children: [
      Expanded(
        child: _StatCard(
          value: _countLabel(_total),
          label: 'Listed',
          color: const Color(0xFFFBF4E5),
          valueColor: const Color(0xFF795400),
        ),
      ),
      const SizedBox(width: 10),
      Expanded(
        child: _StatCard(
          value: _countLabel(_counts['reserved']),
          label: 'Requested',
          color: const Color(0xFFFAF8F7),
          valueColor: const Color(0xFF5C5945),
        ),
      ),
      const SizedBox(width: 10),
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

  Widget _filterBar() => SizedBox(
    height: 62,
    child: ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
      scrollDirection: Axis.horizontal,
      itemCount: _filters.length,
      separatorBuilder: (_, _) => const SizedBox(width: 8),
      itemBuilder: (context, index) {
        final filter = _filters[index];
        final selected = _selectedFilter == filter.value;
        final count = _showPublicView
            ? null
            : filter.value == 'all'
            ? _total
            : _counts[filter.value];
        final label = count == null ? filter.label : '${filter.label} ($count)';
        return ChoiceChip(
          selected: selected,
          label: Text(label),
          onSelected: (_) => _selectFilter(filter.value),
          showCheckmark: false,
          labelStyle: TextStyle(
            color: selected ? Colors.white : SwapifyColors.muted,
            fontSize: 16,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          ),
          backgroundColor: Colors.white,
          selectedColor: SwapifyColors.primary,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          labelPadding: const EdgeInsets.symmetric(horizontal: 4),
          side: BorderSide(
            color: selected ? SwapifyColors.primary : SwapifyColors.border,
          ),
          shape: const StadiumBorder(),
          visualDensity: VisualDensity.standard,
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
    height: 78,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
    decoration: BoxDecoration(
      color: color,
      border: Border.all(color: SwapifyColors.border),
      borderRadius: BorderRadius.circular(13),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: TextStyle(
            fontFamily: 'Fraunces',
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: valueColor,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 14, color: SwapifyColors.muted),
        ),
      ],
    ),
  );
}

class _ClothingCard extends StatelessWidget {
  const _ClothingCard({
    required this.item,
    required this.onTap,
    required this.isPublic,
  });

  final Map<String, dynamic> item;
  final VoidCallback onTap;
  final bool isPublic;

  @override
  Widget build(BuildContext context) {
    final status = item['status']?.toString() ?? 'available';
    final statusColor = switch (status) {
      'reserved' => const Color(0xFF9A956B),
      'swapped' => const Color(0xFF218253),
      _ => const Color(0xFF218253),
    };
    final condition = _conditionLabel(item['condition']?.toString());
    final imageUrl = item['image_url']?.toString() ?? '';
    return Card(
      color: status == 'reserved' ? const Color(0xFFFAF8F7) : Colors.white,
      clipBehavior: Clip.antiAlias,
      elevation: 1,
      shadowColor: Colors.black12,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: SwapifyColors.border),
      ),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: isPublic ? 63 : 48,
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
                        color: const Color(0xFFFFF7F7),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        child: Text(
                          condition,
                          style: const TextStyle(
                            fontSize: 14,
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
              flex: isPublic ? 37 : 52,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (!isPublic)
                      Row(
                        children: [
                          Container(
                            width: 7,
                            height: 7,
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
                                fontSize: 13,
                                color: statusColor,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    const SizedBox(height: 4),
                    Text(
                      '${_categoryLabel(item['type']?.toString())} · Size ${item['size'] ?? '—'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        color: SwapifyColors.muted,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Expanded(
                      child: Text(
                        item['name']?.toString() ?? 'Untitled item',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          height: 1.2,
                        ),
                      ),
                    ),
                    if (_distanceLabel(item) != null) ...[
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on,
                            size: 16,
                            color: SwapifyColors.muted,
                          ),
                          const SizedBox(width: 3),
                          Expanded(
                            child: Text(
                              _distanceLabel(item)!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                color: SwapifyColors.muted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (isPublic) ...[
                      const Divider(
                        height: 14,
                        thickness: 1,
                        color: Color(0xFFECE6E6),
                      ),
                      Text(
                        item['owner']?.toString() ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: SwapifyColors.muted,
                        ),
                      ),
                    ] else ...[
                      const Divider(
                        height: 14,
                        thickness: 1,
                        color: Color(0xFFECE6E6),
                      ),
                      SizedBox(
                        height: 44,
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: onTap,
                          style: FilledButton.styleFrom(
                            padding: EdgeInsets.zero,
                            minimumSize: Size.zero,
                            backgroundColor: status == 'reserved'
                                ? const Color(0xFFA29D6C)
                                : const Color(0xFFFCFAFA),
                            foregroundColor: status == 'reserved'
                                ? Colors.white
                                : SwapifyColors.primary,
                            shape: const StadiumBorder(),
                            textStyle: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          child: Text(
                            status == 'reserved'
                                ? 'View request'
                                : 'View detail',
                          ),
                        ),
                      ),
                    ],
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

class _ClothingDetails extends StatefulWidget {
  const _ClothingDetails({required this.item, required this.isMine});

  final Map<String, dynamic> item;
  final bool isMine;

  @override
  State<_ClothingDetails> createState() => _ClothingDetailsState();
}

class _ClothingDetailsState extends State<_ClothingDetails> {
  final _pageController = PageController();
  int _activeImageIndex = 0;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final imageUrls = (widget.item['image_urls'] as List? ?? const [])
        .whereType<String>()
        .toList();
    final imageUrl = widget.item['image_url']?.toString() ?? '';
    if (imageUrls.isEmpty && imageUrl.isNotEmpty) imageUrls.add(imageUrl);
    final methods = (widget.item['exchange_methods'] as List? ?? const [])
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
                child: PageView.builder(
                  controller: _pageController,
                  scrollBehavior: const MaterialScrollBehavior().copyWith(
                    dragDevices: {
                      PointerDeviceKind.touch,
                      PointerDeviceKind.stylus,
                      PointerDeviceKind.invertedStylus,
                      PointerDeviceKind.trackpad,
                      PointerDeviceKind.mouse,
                    },
                  ),
                  itemCount: imageUrls.isEmpty ? 1 : imageUrls.length,
                  onPageChanged: (index) {
                    setState(() => _activeImageIndex = index);
                  },
                  itemBuilder: (context, index) => imageUrls.isEmpty
                      ? const ColoredBox(
                          color: Color(0xFFF0EFEC),
                          child: Icon(Icons.checkroom_outlined, size: 56),
                        )
                      : Image.network(
                          imageUrls[index],
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const ColoredBox(
                            color: Color(0xFFF0EFEC),
                            child: Icon(Icons.checkroom_outlined, size: 56),
                          ),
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
                  itemBuilder: (context, index) => Semantics(
                    button: true,
                    selected: index == _activeImageIndex,
                    label: 'Photo ${index + 1}',
                    child: InkWell(
                      onTap: () => _pageController.animateToPage(
                        index,
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeInOut,
                      ),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        width: 64,
                        height: 64,
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: index == _activeImageIndex
                                ? SwapifyColors.primary
                                : Colors.transparent,
                            width: 2,
                          ),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: Image.network(
                            imageUrls[index],
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const ColoredBox(
                              color: Color(0xFFF0EFEC),
                              child: Icon(Icons.broken_image_outlined),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 16),
            Text(
              widget.item['name']?.toString() ?? 'Clothing item',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              '${_titleCase(widget.item['type']?.toString() ?? 'Other')} · Size ${widget.item['size'] ?? '—'} · ${_conditionLabel(widget.item['condition']?.toString())}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            Text(
              widget.item['description']?.toString() ?? '',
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
            if (!widget.isMine && widget.item['status'] == 'available') ...[
              const SizedBox(height: 22),
              ProposeSwapButton(
                onPressed: () => Navigator.pop(context, 'swap'),
              ),
            ],
            if (widget.isMine && widget.item['status'] == 'available') ...[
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

class _PinnedDiscoverHeader extends SliverPersistentHeaderDelegate {
  const _PinnedDiscoverHeader({required this.height, required this.child});
  final double height;
  final Widget child;
  @override
  double get minExtent => height;
  @override
  double get maxExtent => height;
  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) => child;
  @override
  bool shouldRebuild(covariant _PinnedDiscoverHeader oldDelegate) =>
      oldDelegate.height != height || oldDelegate.child != child;
}
