import '../../core/api/api_client.dart';
import 'review.dart';

class ReviewRepository {
  ReviewRepository(this.api);
  final ApiClient api;
  Future<List<Review>> forUser(String username) async {
    final data = await api.requestList(
      'profiles/${Uri.encodeComponent(username)}/reviews/',
    );
    return data
        .map((item) => Review.fromJson(Map<String, dynamic>.from(item as Map)))
        .toList();
  }
}
