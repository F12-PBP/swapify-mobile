import 'package:flutter/material.dart';

import '../../auth/auth_widgets.dart';
import '../review.dart';

class ReviewsPage extends StatelessWidget {
  const ReviewsPage({super.key, required this.reviews});
  final List<Review> reviews;
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.white,
    appBar: AppBar(title: const Text('Reviews'), backgroundColor: Colors.white),
    body: reviews.isEmpty
        ? const Center(
            child: Text('No reviews yet.', style: TextStyle(color: mutedText)),
          )
        : ListView.separated(
            padding: const EdgeInsets.all(20),
            itemCount: reviews.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (_, index) => ReviewCard(review: reviews[index]),
          ),
  );
}

class ReviewCard extends StatelessWidget {
  const ReviewCard({super.key, required this.review});
  final Review review;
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
                  review.author.isEmpty ? '?' : review.author[0].toUpperCase(),
                  style: const TextStyle(color: darkRed, fontSize: 12),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      review.author,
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
