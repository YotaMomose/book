import 'package:flutter/foundation.dart';
import '../../../shared/domain/book.dart';

/// 読書ステータス
enum ReadingStatus {
  wantToRead('want_to_read', '読みたい'),
  reading('reading', '読んでいる'),
  finished('finished', '読了');

  final String code;
  final String label;
  const ReadingStatus(this.code, this.label);

  static ReadingStatus fromCode(String? code) {
    return ReadingStatus.values.firstWhere(
      (e) => e.code == code,
      orElse: () => ReadingStatus.wantToRead,
    );
  }
}

/// 本棚への追加元（登録ルート）
enum BookSource {
  manual('manual', '自分で追加'),
  delivery('delivery', '届いた感想から');

  final String code;
  final String label;
  const BookSource(this.code, this.label);

  static BookSource fromCode(String? code) {
    return BookSource.values.firstWhere(
      (e) => e.code == code,
      orElse: () => BookSource.manual,
    );
  }
}

/// ユーザー本棚の書籍アイテム
@immutable
class UserBook {
  final String id;
  final String uid;
  final String bookId;
  final ReadingStatus status;
  final BookSource source; // 自分で追加 or 届いた感想から
  final String? reviewText;
  final bool isPublic; // 他の読者に見られるようにするか（共有するか）
  final bool isSpoiler; // ネタバレを含むかどうか
  final DateTime? startDate;
  final DateTime? finishDate;
  final DateTime createdAt;
  final DateTime updatedAt;

  // 書籍情報の非正規化（一覧表示時の高速化・Firestore読み取り削減）
  final String bookTitle;
  final String bookAuthor;
  final String? bookThumbnailUrl;
  final String? bookIsbn;

  const UserBook({
    required this.id,
    required this.uid,
    required this.bookId,
    required this.status,
    this.source = BookSource.manual,
    this.reviewText,
    this.isPublic = false,
    this.isSpoiler = false,
    this.startDate,
    this.finishDate,
    required this.createdAt,
    required this.updatedAt,
    required this.bookTitle,
    required this.bookAuthor,
    this.bookThumbnailUrl,
    this.bookIsbn,
  });

  /// Bookエンティティへの変換ヘルパー
  Book toBook() {
    return Book(
      id: bookId,
      title: bookTitle,
      author: bookAuthor,
      thumbnailUrl: bookThumbnailUrl,
      isbn: bookIsbn,
    );
  }

  UserBook copyWith({
    String? id,
    String? uid,
    String? bookId,
    ReadingStatus? status,
    BookSource? source,
    String? reviewText,
    bool? isPublic,
    bool? isSpoiler,
    DateTime? startDate,
    DateTime? finishDate,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? bookTitle,
    String? bookAuthor,
    String? bookThumbnailUrl,
    String? bookIsbn,
  }) {
    return UserBook(
      id: id ?? this.id,
      uid: uid ?? this.uid,
      bookId: bookId ?? this.bookId,
      status: status ?? this.status,
      source: source ?? this.source,
      reviewText: reviewText ?? this.reviewText,
      isPublic: isPublic ?? this.isPublic,
      isSpoiler: isSpoiler ?? this.isSpoiler,
      startDate: startDate ?? this.startDate,
      finishDate: finishDate ?? this.finishDate,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      bookTitle: bookTitle ?? this.bookTitle,
      bookAuthor: bookAuthor ?? this.bookAuthor,
      bookThumbnailUrl: bookThumbnailUrl ?? this.bookThumbnailUrl,
      bookIsbn: bookIsbn ?? this.bookIsbn,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'uid': uid,
      'bookId': bookId,
      'status': status.code,
      'source': source.code,
      'reviewText': reviewText,
      'isPublic': isPublic,
      'isSpoiler': isSpoiler,
      'startDate': startDate?.toIso8601String(),
      'finishDate': finishDate?.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
      'bookTitle': bookTitle,
      'bookAuthor': bookAuthor,
      'bookThumbnailUrl': bookThumbnailUrl,
      'bookIsbn': bookIsbn,
    };
  }

  factory UserBook.fromMap(Map<String, dynamic> map, {String? docId}) {
    return UserBook(
      id: docId ?? map['id'] as String? ?? '',
      uid: map['uid'] as String? ?? '',
      bookId: map['bookId'] as String? ?? '',
      status: ReadingStatus.fromCode(map['status'] as String?),
      source: BookSource.fromCode(map['source'] as String?),
      reviewText: map['reviewText'] as String?,
      isPublic: map['isPublic'] as bool? ?? false,
      isSpoiler: map['isSpoiler'] as bool? ?? false,
      startDate: map['startDate'] != null ? DateTime.tryParse(map['startDate'] as String) : null,
      finishDate: map['finishDate'] != null ? DateTime.tryParse(map['finishDate'] as String) : null,
      createdAt: map['createdAt'] != null
          ? DateTime.tryParse(map['createdAt'] as String) ?? DateTime.now()
          : DateTime.now(),
      updatedAt: map['updatedAt'] != null
          ? DateTime.tryParse(map['updatedAt'] as String) ?? DateTime.now()
          : DateTime.now(),
      bookTitle: map['bookTitle'] as String? ?? 'タイトル不明',
      bookAuthor: map['bookAuthor'] as String? ?? '著者不明',
      bookThumbnailUrl: map['bookThumbnailUrl'] as String?,
      bookIsbn: map['bookIsbn'] as String?,
    );
  }
}
