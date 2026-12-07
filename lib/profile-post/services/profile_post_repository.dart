import '../models/profile_post_models.dart';

/// Exception thrown by [ProfilePostRepository] implementations on API or rule errors.
class ProfilePostException implements Exception {
  const ProfilePostException(
    this.message, {
    this.statusCode,
    this.fieldErrors = const {},
    this.isAuthError = false,
  });

  final String message;
  final int? statusCode;
  final Map<String, String> fieldErrors;
  final bool isAuthError;

  @override
  String toString() => message;
}

/// Data source contract for the Profile Post module.
///
/// Mirrors the DRF endpoints in `profile_post/api_views.py` so the UI works
/// identically against the live Django server ([HttpProfilePostRepository])
/// and the in-memory store ([DemoProfilePostRepository]).
abstract class ProfilePostRepository {
  Future<ProfileUserSummary> fetchUserSummary();

  Future<ProfileStats> fetchStats(StatsPeriod period);

  Future<PostsPageResult> fetchPosts(PostFilterQuery query);

  Future<ProfilePost> fetchPostDetail(String postId);

  Future<ProfilePost> createPost(PostDraft draft);

  Future<ProfilePost> updatePost(String postId, PostDraft draft);

  Future<void> deletePost(String postId);

  Future<List<BarterOffer>> fetchOffers(String postId);

  Future<void> selectOffer(String postId, int offerId);

  Future<void> cancelNegotiation(String postId);

  Future<void> completeBarter(String postId);

  Future<BarterReviewEntry> submitReview(
    String postId, {
    required int rating,
    required String comment,
  });

  Future<List<RegionOption>> searchRegions(String query);
}
