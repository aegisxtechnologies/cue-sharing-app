import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/state_holder.dart';
import '../../../data/providers.dart';
import '../../../data/models/post.dart';
import '../../../data/repositories/feed_repository.dart';

/// What the player is writing on the "New post" screen.
@immutable
class ComposeState {
  const ComposeState({
    this.kind = PostKind.text,
    this.breakValue = 60,
    this.text = '',
    this.audience = PostAudience.friends,
  });

  final PostKind kind;
  final int breakValue;
  final String text;
  final PostAudience audience;

  ComposeState copyWith({
    PostKind? kind,
    int? breakValue,
    String? text,
    PostAudience? audience,
  }) {
    return ComposeState(
      kind: kind ?? this.kind,
      breakValue: breakValue ?? this.breakValue,
      text: text ?? this.text,
      audience: audience ?? this.audience,
    );
  }
}

final composeProvider = holder<ComposeState>(const ComposeState());

/// The comment being typed on a post.
final commentDraftProvider = holder<String>('');

class FeedActions {
  FeedActions(this._ref);

  final Ref _ref;

  FeedRepository get _repo => _ref.read(feedRepositoryProvider);

  Future<void> toggleLike(String postId) async {
    await _repo.toggleLike(postId);
    _ref.refreshAllData();
  }

  Future<void> addComment(String postId, String text) async {
    await _repo.addComment(postId, text);
    _ref.refreshAllData();
  }

  /// Publishes what is in [composeProvider] and clears it.
  Future<void> publish() async {
    final c = _ref.read(composeProvider);
    await _repo.createPost(
      kind: c.kind,
      text: c.text,
      breakValue: c.breakValue,
      audience: c.audience,
    );
    _ref.read(composeProvider.notifier).set(const ComposeState());
    _ref.refreshAllData();
  }

  Future<void> shareResult(String matchId) async {
    await _repo.shareResult(matchId);
    _ref.refreshAllData();
  }

  Future<void> deletePost(String postId) async {
    await _repo.deletePost(postId);
    _ref.refreshAllData();
  }

  Future<void> hidePost(String postId) async {
    await _repo.hidePost(postId);
    _ref.refreshAllData();
  }

  Future<void> blockPerson(String personId) async {
    await _ref.read(friendsRepositoryProvider).block(personId);
    _ref.refreshAllData();
  }
}

final feedActionsProvider = Provider<FeedActions>(FeedActions.new);
