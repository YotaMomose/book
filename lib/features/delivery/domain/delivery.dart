import 'package:flutter/foundation.dart';
import '../../../shared/domain/book.dart';

/// 配信タイプ
enum DeliveryType {
  daily('daily', '毎日の一冊'),
  exchange('exchange', '感想交換'),
  adReward('ad_reward', '広告で受け取り');

  final String code;
  final String label;
  const DeliveryType(this.code, this.label);

  static DeliveryType fromCode(String? code) {
    return DeliveryType.values.firstWhere(
      (e) => e.code == code,
      orElse: () => DeliveryType.daily,
    );
  }
}

/// ユーザーに届いた感想エンティティ
@immutable
class Delivery {
  final String id;
  final String reviewId;
  final DeliveryType type;
  final bool isFavorite;
  final DateTime deliveredAt;

  // 感想・書籍情報の非正規化
  final String reviewText;
  final bool isSpoiler;
  final String bookId;
  final String bookTitle;
  final String bookAuthor;
  final String? bookThumbnailUrl;
  final String? bookIsbn;

  const Delivery({
    required this.id,
    required this.reviewId,
    required this.type,
    this.isFavorite = false,
    required this.deliveredAt,
    required this.reviewText,
    this.isSpoiler = false,
    required this.bookId,
    required this.bookTitle,
    required this.bookAuthor,
    this.bookThumbnailUrl,
    this.bookIsbn,
  });

  /// Bookエンティティへの変換ヘルパー（「読みたい本」追加用）
  Book toBook() {
    return Book(
      id: bookId,
      title: bookTitle,
      author: bookAuthor,
      thumbnailUrl: bookThumbnailUrl,
      isbn: bookIsbn,
    );
  }

  Delivery copyWith({
    String? id,
    String? reviewId,
    DeliveryType? type,
    bool? isFavorite,
    DateTime? deliveredAt,
    String? reviewText,
    bool? isSpoiler,
    String? bookId,
    String? bookTitle,
    String? bookAuthor,
    String? bookThumbnailUrl,
    String? bookIsbn,
  }) {
    return Delivery(
      id: id ?? this.id,
      reviewId: reviewId ?? this.reviewId,
      type: type ?? this.type,
      isFavorite: isFavorite ?? this.isFavorite,
      deliveredAt: deliveredAt ?? this.deliveredAt,
      reviewText: reviewText ?? this.reviewText,
      isSpoiler: isSpoiler ?? this.isSpoiler,
      bookId: bookId ?? this.bookId,
      bookTitle: bookTitle ?? this.bookTitle,
      bookAuthor: bookAuthor ?? this.bookAuthor,
      bookThumbnailUrl: bookThumbnailUrl ?? this.bookThumbnailUrl,
      bookIsbn: bookIsbn ?? this.bookIsbn,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'reviewId': reviewId,
      'type': type.code,
      'isFavorite': isFavorite,
      'deliveredAt': deliveredAt.toIso8601String(),
      'reviewText': reviewText,
      'isSpoiler': isSpoiler,
      'bookId': bookId,
      'bookTitle': bookTitle,
      'bookAuthor': bookAuthor,
      'bookThumbnailUrl': bookThumbnailUrl,
      'bookIsbn': bookIsbn,
    };
  }

  factory Delivery.fromMap(Map<String, dynamic> map, {String? docId}) {
    return Delivery(
      id: docId ?? map['id'] as String? ?? '',
      reviewId: map['reviewId'] as String? ?? '',
      type: DeliveryType.fromCode(map['type'] as String?),
      isFavorite: map['isFavorite'] as bool? ?? false,
      deliveredAt: map['deliveredAt'] != null
          ? DateTime.tryParse(map['deliveredAt'] as String) ?? DateTime.now()
          : DateTime.now(),
      reviewText: map['reviewText'] as String? ?? '',
      isSpoiler: map['isSpoiler'] as bool? ?? false,
      bookId: map['bookId'] as String? ?? '',
      bookTitle: map['bookTitle'] as String? ?? 'タイトル不明',
      bookAuthor: map['bookAuthor'] as String? ?? '著者不明',
      bookThumbnailUrl: map['bookThumbnailUrl'] as String?,
      bookIsbn: map['bookIsbn'] as String?,
    );
  }
}
