import '../models/post.dart';

enum PostAudience { friends, clubs }

abstract interface class FeedRepository {
  /// The most recent posts the player can see. Each post carries its comment
  /// count; the comments themselves come from [comments].
  Future<List<Post>> posts();

  /// The comments on one post, oldest first.
  Future<List<Comment>> comments(String postId);

  Future<void> toggleLike(String postId);

  Future<void> addComment(String postId, String text);

  Future<void> createPost({
    required PostKind kind,
    required String text,
    int breakValue = 0,
    PostAudience audience = PostAudience.friends,
  });

  Future<void> shareResult(String matchId);

  Future<void> deletePost(String postId);

  Future<void> hidePost(String postId);

  /// Reports a post or a user. [reason] is one of the report reasons
  /// ("Betting or gambling" exists only as a report reason).
  Future<void> report({required String targetId, required String reason});
}
