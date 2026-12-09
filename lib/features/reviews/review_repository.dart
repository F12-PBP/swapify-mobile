import '../../core/api/api_client.dart';
import 'review.dart';

class ReviewRepository {
  ReviewRepository(this.api);
  final ApiClient api;
  Future<List<Review>> given() async {
    final data = await api.requestList('reviews/given/');
    return data
        .map((item) => Review.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }

  Future<void> submit({
    required String transactionId,
    required int rating,
    required String comment,
  }) async {
    await api.request(
      'POST',
      'transactions/${Uri.encodeComponent(transactionId)}/reviews/',
      data: {'rating': rating, 'comment': comment},
    );
  }

  Future<List<Review>> forUser(String username) async {
    final data = await api.requestList(
      'profiles/${Uri.encodeComponent(username)}/reviews/',
    );
    return data
        .map((item) => Review.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }
}
