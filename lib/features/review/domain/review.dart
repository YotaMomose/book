import 'package:flutter/foundation.dart';
import '../../../core/constants/app_constants.dart';

/// 投稿された感想モデル（感想プール用）
@immutable
class Review {
  final String id;
  final String uid; // 投稿者UID（サーバー側管理、クライアントには非公開）
  final String bookId;
  final String text; // 20〜2000文字
  final String bookTitle;
  final String bookAuthor;
  final String? bookThumbnailUrl;
  final String? bookIsbn;
  final DateTime createdAt;
  final bool isActive;
  final bool isSpoiler; // ネタバレを含むかどうか

  const Review({
    required this.id,
    required this.uid,
    required this.bookId,
    required this.text,
    required this.bookTitle,
    required this.bookAuthor,
    this.bookThumbnailUrl,
    this.bookIsbn,
    required this.createdAt,
    this.isActive = true,
    this.isSpoiler = false,
  });

  /// 文字数バリデーション（20〜2000文字）
  static bool isValidLength(String text) {
    final length = text.trim().length;
    return length >= AppConstants.minReviewLength && length <= AppConstants.maxReviewLength;
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'uid': uid,
      'bookId': bookId,
      'text': text,
      'bookTitle': bookTitle,
      'bookAuthor': bookAuthor,
      'bookThumbnailUrl': bookThumbnailUrl,
      'bookIsbn': bookIsbn,
      'createdAt': createdAt.toIso8601String(),
      'isActive': isActive,
      'isSpoiler': isSpoiler,
    };
  }

  factory Review.fromMap(Map<String, dynamic> map, {String? docId}) {
    return Review(
      id: docId ?? map['id'] as String? ?? '',
      uid: map['uid'] as String? ?? '',
      bookId: map['bookId'] as String? ?? '',
      text: map['text'] as String? ?? '',
      bookTitle: map['bookTitle'] as String? ?? 'タイトル不明',
      bookAuthor: map['bookAuthor'] as String? ?? '著者不明',
      bookThumbnailUrl: map['bookThumbnailUrl'] as String?,
      bookIsbn: map['bookIsbn'] as String?,
      createdAt: map['createdAt'] != null
          ? DateTime.tryParse(map['createdAt'] as String) ?? DateTime.now()
          : DateTime.now(),
      isActive: map['isActive'] as bool? ?? true,
      isSpoiler: map['isSpoiler'] as bool? ?? false,
    );
  }

  Review copyWith({
    String? id,
    String? uid,
    String? bookId,
    String? text,
    String? bookTitle,
    String? bookAuthor,
    String? bookThumbnailUrl,
    String? bookIsbn,
    DateTime? createdAt,
    bool? isActive,
    bool? isSpoiler,
  }) {
    return Review(
      id: id ?? this.id,
      uid: uid ?? this.uid,
      bookId: bookId ?? this.bookId,
      text: text ?? this.text,
      bookTitle: bookTitle ?? this.bookTitle,
      bookAuthor: bookAuthor ?? this.bookAuthor,
      bookThumbnailUrl: bookThumbnailUrl ?? this.bookThumbnailUrl,
      bookIsbn: bookIsbn ?? this.bookIsbn,
      createdAt: createdAt ?? this.createdAt,
      isActive: isActive ?? this.isActive,
      isSpoiler: isSpoiler ?? this.isSpoiler,
    );
  }
}
