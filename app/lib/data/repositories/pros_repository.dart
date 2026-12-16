import '../models/pro_player.dart';

abstract interface class ProsRepository {
  Future<List<ProPlayer>> pros();

  Future<Set<String>> followedIds();

  Future<void> toggleFollow(String proId);
}
