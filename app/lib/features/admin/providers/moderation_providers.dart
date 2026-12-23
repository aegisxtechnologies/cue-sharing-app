import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/moderation.dart';
import '../../../data/providers.dart';

final openReportsProvider = FutureProvider<List<ModerationReport>>(
  (ref) => ref.watch(moderationRepositoryProvider).openReports(),
);

final disputesProvider = FutureProvider<List<ModerationDispute>>(
  (ref) => ref.watch(moderationRepositoryProvider).disputes(),
);

final clubSuggestionsProvider = FutureProvider<List<ClubSuggestion>>(
  (ref) => ref.watch(moderationRepositoryProvider).clubSuggestions(),
);

class ModerationActions {
  ModerationActions(this._ref);

  final Ref _ref;

  void _refresh() {
    _ref.invalidate(openReportsProvider);
    _ref.invalidate(disputesProvider);
    _ref.invalidate(clubSuggestionsProvider);
    _ref.refreshAllData();
  }

  Future<void> resolveReport(String id) async {
    await _ref.read(moderationRepositoryProvider).resolveReport(id);
    _refresh();
  }

  /// Removes the post and marks the report resolved.
  Future<void> removePost(ModerationReport report) async {
    final repo = _ref.read(moderationRepositoryProvider);
    await repo.removePost(report.targetId);
    await repo.resolveReport(report.id);
    _refresh();
  }

  Future<void> closeDispute(String id) async {
    await _ref.read(moderationRepositoryProvider).closeDispute(id);
    _refresh();
  }

  Future<void> approveSuggestion(ClubSuggestion s) async {
    await _ref.read(moderationRepositoryProvider).approveSuggestion(s);
    _refresh();
  }

  Future<void> dismissSuggestion(String id) async {
    await _ref.read(moderationRepositoryProvider).dismissSuggestion(id);
    _refresh();
  }
}

final moderationActionsProvider = Provider<ModerationActions>(
  ModerationActions.new,
);
