import 'package:flutter/foundation.dart';

enum PostKind { text, breakScore, result }

@immutable
class Comment {
  const Comment({required this.byId, required this.text});

  final String byId;
  final String text;
}

@immutable
class Post {
  const Post({
    required this.id,
    required this.authorId,
    required this.when,
    required this.kind,
    required this.text,
    this.clubId,
    this.breakValue = 0,
    this.opponentId,
    this.scoreMine = 0,
    this.scoreTheirs = 0,
    this.format = '',
    this.highBreak = 0,
    this.likes = 0,
    this.liked = false,
    this.comments = const [],
  });

  final String id;
  final String authorId;
  final String? clubId;
  final String when;
  final PostKind kind;
  final String text;

  /// For [PostKind.breakScore].
  final int breakValue;

  /// For [PostKind.result]: the author's score is [scoreMine].
  final String? opponentId;
  final int scoreMine;
  final int scoreTheirs;
  final String format;
  final int highBreak;

  final int likes;
  final bool liked;
  final List<Comment> comments;

  Post copyWith({int? likes, bool? liked, List<Comment>? comments}) {
    return Post(
      id: id,
      authorId: authorId,
      when: when,
      kind: kind,
      text: text,
      clubId: clubId,
      breakValue: breakValue,
      opponentId: opponentId,
      scoreMine: scoreMine,
      scoreTheirs: scoreTheirs,
      format: format,
      highBreak: highBreak,
      likes: likes ?? this.likes,
      liked: liked ?? this.liked,
      comments: comments ?? this.comments,
    );
  }
}
