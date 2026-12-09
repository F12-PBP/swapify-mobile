import 'package:flutter/material.dart';
import 'package:swapify_mobile/core/api/api_client.dart';

import '../review_repository.dart';

import '../../auth/auth_widgets.dart';
import '../review.dart';

class ReviewsPage extends StatefulWidget {
  const ReviewsPage({
    super.key,
    required this.reviews,
    this.ownerName,
    this.api,
  });
  final List<Review> reviews;
  final String? ownerName;
  final ApiClient? api;

  @override
  State<ReviewsPage> createState() => _ReviewsPageState();
}

class _ReviewsPageState extends State<ReviewsPage> {
  int? _rating;
  bool _given = false;
  bool _loadingGiven = false;
  String? _givenError;
  List<Review>? _givenReviews;

  Future<void> _selectGiven() async {
    setState(() {
      _given = true;
      _rating = null;
    });
    if (_givenReviews != null || _loadingGiven || widget.api == null) return;
    setState(() {
      _loadingGiven = true;
      _givenError = null;
    });
    try {
      final result = await ReviewRepository(widget.api!).given();
      if (mounted) setState(() => _givenReviews = result);
    } catch (_) {
      if (mounted) {
        setState(() => _givenError = 'Could not load given reviews.');
      }
    } finally {
      if (mounted) setState(() => _loadingGiven = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final reviews = _given
        ? (_givenReviews ?? const <Review>[])
        : widget.reviews;
    final count = reviews.length;
    final average = count == 0
        ? 0.0
        : reviews.fold<int>(0, (sum, review) => sum + review.rating) / count;
    final filtered = _rating == null
        ? reviews
        : reviews.where((review) => review.rating == _rating).toList();
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        top: false,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Container(
                height: MediaQuery.paddingOf(context).top + 155,
                decoration: const BoxDecoration(
                  color: Color(0xff73141d),
                  borderRadius: BorderRadius.vertical(
                    bottom: Radius.circular(24),
                  ),
                ),
                child: Stack(
                  children: [
                    Positioned(
                      right: -20,
                      bottom: -15,
                      child: Image.asset(
                        'assets/images/onboarding/mascot_shopping_haul.png',
                        width: 145,
                        height: 145,
                        fit: BoxFit.contain,
                      ),
                    ),
                    Positioned(
                      left: 16,
                      top: MediaQuery.paddingOf(context).top + 5,
                      child: IconButton(
                        onPressed: () => Navigator.pop(context),
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.white.withValues(alpha: .15),
                          foregroundColor: Colors.white,
                        ),
                        icon: const Icon(Icons.chevron_left),
                      ),
                    ),
                    Positioned(
                      left: 20,
                      bottom: 25,
                      right: 105,
                      child: Text(
                        widget.ownerName == null
                            ? 'My Reviews'
                            : "${widget.ownerName}’s Reviews",
                        maxLines: 2,
                        style: const TextStyle(
                          fontFamily: 'Fraunces',
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.all(20),
              sliver: SliverList.list(
                children: [
                  if (widget.ownerName == null && widget.api != null) ...[
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: const Color(0xfff5f1f1),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextButton(
                              style: TextButton.styleFrom(
                                backgroundColor: !_given
                                    ? Colors.white
                                    : Colors.transparent,
                                foregroundColor: !_given ? darkRed : mutedText,
                              ),
                              onPressed: () => setState(() {
                                _given = false;
                                _rating = null;
                              }),
                              child: Text(
                                'Received (${widget.reviews.length})',
                              ),
                            ),
                          ),
                          Expanded(
                            child: TextButton(
                              style: TextButton.styleFrom(
                                backgroundColor: _given
                                    ? Colors.white
                                    : Colors.transparent,
                                foregroundColor: _given ? darkRed : mutedText,
                              ),
                              onPressed: _selectGiven,
                              child: Text(
                                _givenReviews == null
                                    ? 'Given'
                                    : 'Given (${_givenReviews!.length})',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_given && _loadingGiven)
                      const Center(child: CircularProgressIndicator()),
                    if (_given && _givenError != null)
                      TextButton(
                        onPressed: _selectGiven,
                        child: Text('$_givenError Tap to retry'),
                      ),
                    const SizedBox(height: 12),
                  ],
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      border: Border.all(color: const Color(0xffede8e8)),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 98,
                          child: Column(
                            children: [
                              Text(
                                count == 0 ? '—' : average.toStringAsFixed(1),
                                style: const TextStyle(
                                  fontFamily: 'Fraunces',
                                  fontWeight: FontWeight.bold,
                                  fontSize: 38,
                                  color: darkRed,
                                ),
                              ),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: List.generate(
                                  5,
                                  (index) => Icon(
                                    index < average.round()
                                        ? Icons.star_rounded
                                        : Icons.star_outline_rounded,
                                    color: const Color(0xff9e9766),
                                    size: 16,
                                  ),
                                ),
                              ),
                              Text(
                                '$count ${count == 1 ? 'review' : 'reviews'}',
                                style: const TextStyle(
                                  color: mutedText,
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            children: [
                              for (var star = 5; star >= 1; star--)
                                Builder(
                                  builder: (context) {
                                    final total = reviews
                                        .where(
                                          (review) => review.rating == star,
                                        )
                                        .length;
                                    return Padding(
                                      padding: const EdgeInsets.symmetric(
                                        vertical: 3,
                                      ),
                                      child: Row(
                                        children: [
                                          Text(
                                            '$star',
                                            style: const TextStyle(
                                              fontSize: 10,
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Expanded(
                                            child: ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              child: LinearProgressIndicator(
                                                value: count == 0
                                                    ? 0
                                                    : total / count,
                                                minHeight: 5,
                                                backgroundColor: const Color(
                                                  0xfff8e5e5,
                                                ),
                                                color: const Color(0xfff4b843),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          SizedBox(
                                            width: 20,
                                            child: Text(
                                              '$total',
                                              textAlign: TextAlign.right,
                                              style: const TextStyle(
                                                fontSize: 10,
                                                color: mutedText,
                                              ),
                                            ),
                                          ),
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
                  const SizedBox(height: 16),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final value in <int?>[null, 5, 4, 3, 2, 1])
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(
                                value == null
                                    ? 'All ($count)'
                                    : '$value stars (${reviews.where((review) => review.rating == value).length})',
                              ),
                              selected: _rating == value,
                              showCheckmark: false,
                              selectedColor: darkRed,
                              backgroundColor: Colors.white,
                              labelStyle: TextStyle(
                                color: _rating == value
                                    ? Colors.white
                                    : mutedText,
                                fontSize: 12,
                              ),
                              shape: const StadiumBorder(
                                side: BorderSide(color: Color(0xffb7a6a6)),
                              ),
                              onSelected: (_) =>
                                  setState(() => _rating = value),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (filtered.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(
                        child: Text(
                          'No reviews yet.',
                          style: TextStyle(color: mutedText),
                        ),
                      ),
                    )
                  else
                    for (final review in filtered)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: ReviewCard(
                          review: review,
                          showRecipient: _given,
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

class ReviewCard extends StatelessWidget {
  const ReviewCard({
    super.key,
    required this.review,
    this.showRecipient = false,
  });
  final Review review;
  final bool showRecipient;
  @override
  Widget build(BuildContext context) {
    final date = review.createdAt?.toLocal();
    final dateLabel = date == null
        ? ''
        : '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xfffbfafa),
        border: Border.all(color: const Color(0xffede8e8)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: const Color(0xfffbe6e8),
                child: Text(
                  (showRecipient ? review.recipient : review.author).isEmpty
                      ? '?'
                      : (showRecipient ? review.recipient : review.author)[0]
                            .toUpperCase(),
                  style: const TextStyle(color: darkRed, fontSize: 12),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      showRecipient ? review.recipient : review.author,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (dateLabel.isNotEmpty)
                      Text(
                        dateLabel,
                        style: const TextStyle(
                          fontSize: 10,
                          color: Color(0xff988385),
                        ),
                      ),
                  ],
                ),
              ),
              const Icon(
                Icons.star_rounded,
                color: Color(0xff9e9766),
                size: 18,
              ),
              Text(
                ' ${review.rating}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          if (review.comment.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              review.comment,
              style: const TextStyle(
                fontSize: 14,
                height: 1.4,
                color: Color(0xff443a3b),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
