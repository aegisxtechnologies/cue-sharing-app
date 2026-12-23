import '../models/moderation.dart';

/// Tools for moderators: players listed at `admins/{uid}` in the Firebase
/// console. Everyone else gets nothing back (the rules refuse it).
abstract interface class ModerationRepository {
  /// True when the signed-in player is a moderator.
  Future<bool> isModerator();

  /// Reports not resolved yet, newest first.
  Future<List<ModerationReport>> openReports();

  Future<void> resolveReport(String reportId);

  /// Removes a reported post (and everything under it).
  Future<void> removePost(String postId);

  Future<List<ModerationDispute>> disputes();

  /// Removes a dispute record once it is handled.
  Future<void> closeDispute(String disputeId);

  Future<List<ClubSuggestion>> clubSuggestions();

  /// Adds the suggested club to the club list and removes the suggestion.
  Future<void> approveSuggestion(ClubSuggestion suggestion);

  Future<void> dismissSuggestion(String suggestionId);
}

/// The sample data has no moderators.
class NoModerationRepository implements ModerationRepository {
  const NoModerationRepository();

  @override
  Future<bool> isModerator() async => false;

  @override
  Future<List<ModerationReport>> openReports() async => const [];

  @override
  Future<void> resolveReport(String reportId) async {}

  @override
  Future<void> removePost(String postId) async {}

  @override
  Future<List<ModerationDispute>> disputes() async => const [];

  @override
  Future<void> closeDispute(String disputeId) async {}

  @override
  Future<List<ClubSuggestion>> clubSuggestions() async => const [];

  @override
  Future<void> approveSuggestion(ClubSuggestion suggestion) async {}

  @override
  Future<void> dismissSuggestion(String suggestionId) async {}
}
