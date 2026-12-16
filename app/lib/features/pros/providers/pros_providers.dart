import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../data/models/pro_player.dart';
import '../../../data/providers.dart';

/// The list of pros and which of them the player follows.
@immutable
class ProsView {
  const ProsView({required this.pros, required this.followed});

  final List<ProPlayer> pros;
  final Set<String> followed;
}

final prosViewProvider = FutureProvider<ProsView>((ref) async {
  return ProsView(
    pros: await ref.watch(prosProvider.future),
    followed: await ref.watch(followedProsProvider.future),
  );
});

/// One pro and whether the player follows them.
@immutable
class ProDetailView {
  const ProDetailView({required this.pro, required this.following});

  final ProPlayer pro;
  final bool following;
}

final proDetailViewProvider = FutureProvider.family<ProDetailView, String>((
  ref,
  id,
) async {
  return ProDetailView(
    pro: await ref.watch(proProvider(id).future),
    following: (await ref.watch(followedProsProvider.future)).contains(id),
  );
});

class ProsActions {
  ProsActions(this._ref);

  final Ref _ref;

  Future<void> toggleFollow(String proId) async {
    await _ref.read(prosRepositoryProvider).toggleFollow(proId);
    _ref.refreshAllData();
  }
}

final prosActionsProvider = Provider<ProsActions>(ProsActions.new);
