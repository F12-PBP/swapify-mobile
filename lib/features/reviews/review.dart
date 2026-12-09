class Review {
  Review.fromJson(Map<String, dynamic> json)
    : author = json['author'] as String? ?? '',
      recipient = json['recipient'] as String? ?? '',
      comment = json['comment'] as String? ?? '',
      rating = (json['rating'] as num).toInt(),
      createdAt = DateTime.tryParse(json['created_at'] as String? ?? '');
  final String author, recipient, comment;
  final int rating;
  final DateTime? createdAt;
}
