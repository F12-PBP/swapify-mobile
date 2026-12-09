import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:swapify_mobile/core/api/api_client.dart';
import 'package:swapify_mobile/core/theme/app_theme.dart';
import 'package:swapify_mobile/core/widgets/app_snackbar.dart';
import 'package:swapify_mobile/features/chat/screens/chat_repository.dart';
import 'package:swapify_mobile/features/chat/screens/chat_room_page.dart';
import 'package:swapify_mobile/features/reviews/widgets/review_sheet.dart';
import 'package:swapify_mobile/features/swaps/data/swap_repository.dart';
import 'package:swapify_mobile/features/swaps/models/swap_request.dart';
import 'package:swapify_mobile/features/swaps/state/swaps_controller.dart';
import 'package:swapify_mobile/features/swaps/widgets/swap_bits.dart';
import 'package:swapify_mobile/features/swaps/widgets/swap_card.dart';
import 'package:swapify_mobile/features/swaps/widgets/swap_detail_sheet.dart';
import 'package:swapify_mobile/features/swaps/widgets/swaps_header.dart';

import 'package:swapify_mobile/features/transactions/screens/transaction_detail.dart';
import 'package:swapify_mobile/features/transactions/services/transaction_service.dart'
    hide ApiException;

class SwapsPage extends StatefulWidget {
  const SwapsPage({super.key, required this.api, this.onDiscover});

  final ApiClient api;
  final VoidCallback? onDiscover;

  @override
  State<SwapsPage> createState() => SwapsPageState();
}

class SwapsPageState extends State<SwapsPage> {
  late final _controller = SwapsController(SwapRepository(widget.api));
  final _searchText = TextEditingController();
  Timer? _searchDelay;
  bool _searching = false;
  bool _visible = false;

  void showSent() => _controller.setRole(SwapRole.sent);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // The shell keeps every tab alive and pauses the hidden ones' tickers, so
    // this reloads the list each time the person comes back to it.
    final visible = TickerMode.valuesOf(context).enabled;
    if (visible && !_visible) _controller.refresh();
    _visible = visible;
  }

  @override
  void dispose() {
    _searchDelay?.cancel();
    _searchText.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _pullToRefresh() async {
    await _controller.refresh();
    final error = _controller.error;
    // Without cards, the page itself shows the error.
    if (!mounted || error == null || _controller.swaps.isEmpty) return;
    showAppMessage(context, error, kind: AppMessageKind.error);
  }

  void _onSearchChanged(String text) {
    _searchDelay?.cancel();
    _searchDelay = Timer(
      const Duration(milliseconds: 350),
      () => _controller.setSearch(text),
    );
  }

  void _toggleSearch() {
    setState(() => _searching = !_searching);
    if (_searching) return;
    _searchDelay?.cancel();
    _searchText.clear();
    _controller.setSearch('');
  }

  void _clearFilters() {
    _searchDelay?.cancel();
    _searchText.clear();
    setState(() => _searching = false);
    _controller.clearFilters();
  }

  Future<void> _openDetail(SwapRequest swap) async {
    final result = await showSwapSheet<SwapSheetResult>(
      context,
      (_) => SwapDetailSheet(controller: _controller, swap: swap),
    );
    if (result == null || !mounted) return;
    switch (result.destination) {
      case SwapDestination.chat:
        await _openChat(result.swap);
      case SwapDestination.transaction:
        await _openTransaction(result.swap);
    }
  }

  Future<void> _openChat(SwapRequest swap) async {
    try {
      final rooms = await ChatRepository(widget.api).loadRooms();
      if (!mounted) return;
      final room = rooms
          .where((room) => room.id == swap.chatRoomId)
          .firstOrNull;
      if (room == null) {
        showAppMessage(
          context,
          'This chat is no longer available.',
          kind: AppMessageKind.error,
        );
        return;
      }
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => ChatRoomPage(api: widget.api, room: room),
        ),
      );
    } catch (error) {
      if (!mounted) return;
      showAppMessage(
        context,
        swapErrorMessage(error),
        kind: AppMessageKind.error,
      );
    }
  }

  Future<void> _openTransaction(SwapRequest swap) async {
    final transactionId = swap.transactionId;
    if (transactionId == null) return;

    final service = TransactionService(widget.api);

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final transaction = await service.getTransaction(transactionId);
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop();

      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => TransactionDetailScreen(
            transaction: transaction,
            swapRequestStatus: swap.status.name,
            requesterName: swap.requester,
            ownerName: swap.owner,
            isRequester: !swap.isReceived,
            service: service,
            api: widget.api,
            hasReviewed: swap.hasReviewed,
            onWriteReview: (detailContext) => showReviewFlow(
              detailContext,
              api: widget.api,
              swap: swap,
              eligible: true,
              backLabel: 'Back to transaction',
              onDiscover: () {
                if (detailContext.mounted) Navigator.of(detailContext).pop();
                widget.onDiscover?.call();
              },
            ),
          ),
        ),
      );
      if (mounted) await _controller.refresh();
    } catch (error) {
      if (!mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      showAppMessage(
        context,
        swapErrorMessage(error),
        kind: AppMessageKind.error,
      );
    }
  }

  Future<void> _openReview(SwapRequest swap) async {
    await showReviewFlow(
      context,
      api: widget.api,
      swap: swap,
      onDiscover: widget.onDiscover,
    );
    if (mounted) await _controller.refresh();
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
    value: SystemUiOverlayStyle.light,
    child: ColoredBox(
      color: SwapifyColors.surface,
      child: SwapTextStyle(
        child: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) => Column(
            children: [
              SwapsHeader(
                role: _controller.role,
                counts: _controller.counts,
                onRoleChanged: _controller.setRole,
                searching: _searching,
                searchController: _searchText,
                onSearchChanged: _onSearchChanged,
                onToggleSearch: _toggleSearch,
              ),
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _pullToRefresh,
                  child: CustomScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    slivers: [
                      SliverToBoxAdapter(
                        child: _centered(
                          _StatusFilter(
                            selected: _controller.status,
                            onSelected: _controller.setStatus,
                          ),
                        ),
                      ),
                      _list(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _centered(Widget child) => Center(
    heightFactor: 1,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 600),
      child: SizedBox(width: double.infinity, child: child),
    ),
  );

  Widget _list() {
    final swaps = _controller.swaps;
    if (swaps.isEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: Center(
          child: Padding(padding: const EdgeInsets.all(32), child: _nothing()),
        ),
      );
    }
    final hasFooter = _controller.hasMore;
    return SliverPadding(
      padding: const EdgeInsets.only(bottom: 24),
      sliver: SliverList.separated(
        itemCount: swaps.length + (hasFooter ? 1 : 0),
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (_, index) {
          if (index == swaps.length) return _footer();
          final swap = swaps[index];
          return _centered(
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: SwapCard(
                key: ValueKey(swap.id),
                swap: swap,
                onTap: () => _openDetail(swap),
                onReview: () => _openReview(swap),
              ),
            ),
          );
        },
      ),
    );
  }

  /// Being built means the end of the list is near, so fetch the next page.
  Widget _footer() {
    final error = _controller.moreError;
    if (error != null) {
      return Center(
        child: TextButton(
          onPressed: _controller.loadMore,
          child: const Text('Couldn’t load more. Try again'),
        ),
      );
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _controller.loadMore();
    });
    return const Padding(
      padding: EdgeInsets.all(12),
      child: Center(child: CircularProgressIndicator()),
    );
  }

  /// What to show while there are no cards.
  Widget _nothing() {
    if (_controller.loading) return const CircularProgressIndicator();
    final error = _controller.error;
    if (error != null) {
      return _Notice(
        title: 'Couldn’t load your swaps',
        body: error,
        action: 'Try again',
        onAction: _controller.retry,
      );
    }
    if (_controller.hasFilters) {
      return _Notice(
        title: 'No matching swaps',
        body: 'Try another status or search.',
        action: 'Clear filters',
        onAction: _clearFilters,
      );
    }
    return _controller.role == SwapRole.received
        ? const _Notice(
            title: 'No requests yet',
            body: 'When someone wants one of your pieces, it shows up here.',
          )
        : const _Notice(
            title: 'Nothing sent yet',
            body: 'Swaps you ask for will show up here.',
          );
  }
}

class _StatusFilter extends StatelessWidget {
  const _StatusFilter({required this.selected, required this.onSelected});

  final SwapStatus? selected;
  final ValueChanged<SwapStatus?> onSelected;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
    child: Row(
      spacing: 8,
      children: [
        for (final status in [null, ...SwapStatus.values])
          SwapChip(
            label: status?.label ?? 'All',
            active: status == selected,
            onTap: () => onSelected(status),
          ),
      ],
    ),
  );
}

class _Notice extends StatelessWidget {
  const _Notice({
    required this.title,
    required this.body,
    this.action,
    this.onAction,
  });

  final String title;
  final String body;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    spacing: 8,
    children: [
      Text(
        title,
        textAlign: TextAlign.center,
        style: swapHeading(20, lineHeight: 28, color: SwapifyColors.primary),
      ),
      Text(body, textAlign: TextAlign.center),
      if (action != null)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: OutlinedButton(onPressed: onAction, child: Text(action!)),
        ),
    ],
  );
}
