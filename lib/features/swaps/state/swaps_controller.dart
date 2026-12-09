import 'package:flutter/foundation.dart';

import 'package:swapify_mobile/core/api/api_client.dart';
import 'package:swapify_mobile/features/swaps/data/swap_repository.dart';
import 'package:swapify_mobile/features/swaps/models/swap_request.dart';

/// Holds the swap list for the chosen tab, status and search text.
class SwapsController extends ChangeNotifier {
  SwapsController(this._repository);

  final SwapRepository _repository;

  SwapRole role = SwapRole.received;
  SwapStatus? status;
  String search = '';

  List<SwapRequest> swaps = const [];

  /// Total requests per tab, ignoring the status filter and search.
  Map<SwapRole, int> counts = const {};

  /// `true` until the current filters have produced a list or an error.
  bool loading = true;
  bool hasMore = false;
  String? error;
  String? moreError;

  bool get hasFilters => status != null || search.isNotEmpty;

  int _page = 1;
  bool _loadingMore = false;
  bool _disposed = false;

  // Bumped on every reload so that answers to older questions are dropped.
  int _generation = 0;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  Future<void> setRole(SwapRole value) async {
    if (value == role) return;
    role = value;
    await _restart();
  }

  Future<void> setStatus(SwapStatus? value) async {
    if (value == status) return;
    status = value;
    await _restart();
  }

  Future<void> setSearch(String value) async {
    final text = value.trim();
    if (text == search) return;
    search = text;
    await _restart();
  }

  Future<void> clearFilters() async {
    status = null;
    search = '';
    await _restart();
  }

  Future<void> retry() => _restart();

  Future<void> _restart() {
    swaps = const [];
    _page = 1;
    hasMore = false;
    loading = true;
    notifyListeners();
    return refresh();
  }

  /// Reloads every page shown so far, keeping the old list on screen meanwhile.
  Future<void> refresh() async {
    final generation = ++_generation;
    _loadingMore = false;
    try {
      final countsFuture = _loadCounts();
      final listFuture = _loadPages(_page);
      // Wait for both, so that a failure in one never goes unhandled.
      await Future.wait([countsFuture, listFuture]);
      if (_isStale(generation)) return;
      final list = await listFuture;
      counts = await countsFuture;
      swaps = list.swaps;
      hasMore = list.hasMore;
      _page = list.pages;
      error = null;
      moreError = null;
    } catch (failure) {
      if (_isStale(generation)) return;
      error = swapErrorMessage(failure);
    }
    loading = false;
    notifyListeners();
  }

  Future<void> loadMore() async {
    if (_loadingMore || !hasMore) return;
    final generation = _generation;
    _loadingMore = true;
    if (moreError != null) {
      moreError = null;
      notifyListeners();
    }
    try {
      final result = await _list(_page + 1);
      if (_isStale(generation)) return;
      final known = {for (final swap in swaps) swap.id};
      swaps = [
        ...swaps,
        // A new request shifts the pages, so one can come back twice.
        for (final swap in result.swaps)
          if (!known.contains(swap.id)) swap,
      ];
      _page++;
      hasMore = result.hasMore;
    } catch (failure) {
      if (_isStale(generation)) return;
      moreError = swapErrorMessage(failure);
    }
    _loadingMore = false;
    notifyListeners();
  }

  /// Accepts, rejects or cancels a request. Failures are rethrown so that the
  /// screen the person is looking at can show them.
  Future<SwapRequest> act(int id, SwapAction action) async {
    final updated = await _repository.act(id, action);
    _put(updated);
    return updated;
  }

  /// Re-reads one request after the server refused an action on it.
  Future<SwapRequest> reload(int id) async {
    final updated = await _repository.fetch(id);
    _put(updated);
    return updated;
  }

  Future<void> review(SwapRequest swap, int rating, String comment) async {
    await _repository.review(swap.transactionId!, rating, comment.trim());
    if (!_disposed) await refresh();
  }

  void _put(SwapRequest updated) {
    if (_disposed) return;
    swaps = [for (final swap in swaps) swap.id == updated.id ? updated : swap];
    notifyListeners();
    // The request may no longer match the status filter.
    if (status != null) refresh();
  }

  Future<({List<SwapRequest> swaps, bool hasMore, int pages})> _loadPages(
    int wanted,
  ) async {
    var result = await _list(1);
    final swaps = [...result.swaps];
    var page = 1;
    while (result.hasMore && page < wanted) {
      result = await _list(++page);
      swaps.addAll(result.swaps);
    }
    return (swaps: swaps, hasMore: result.hasMore, pages: page);
  }

  Future<SwapPage> _list(int page) =>
      _repository.list(role: role, status: status, search: search, page: page);

  Future<Map<SwapRole, int>> _loadCounts() async {
    final pages = await Future.wait([
      for (final role in SwapRole.values) _repository.list(role: role),
    ]);
    return {
      for (final (index, role) in SwapRole.values.indexed)
        role: pages[index].count,
    };
  }

  bool _isStale(int generation) => _disposed || generation != _generation;
}

String swapErrorMessage(Object error) => error is ApiException
    ? error.message
    : 'Something went wrong. Please try again.';
