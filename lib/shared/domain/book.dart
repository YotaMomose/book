import 'package:flutter/foundation.dart';

/// 書籍マスターエンティティ
@immutable
class Book {
  final String id;
  final String title;
  final String author;
  final String? publisher;
  final String? publishedDate;
  final String? isbn;
  final String? thumbnailUrl;
  final String? description;
  final DateTime? createdAt;

  const Book({
    required this.id,
    required this.title,
    required this.author,
    this.publisher,
    this.publishedDate,
    this.isbn,
    this.thumbnailUrl,
    this.description,
    this.createdAt,
  });

  Book copyWith({
    String? id,
    String? title,
    String? author,
    String? publisher,
    String? publishedDate,
    String? isbn,
    String? thumbnailUrl,
    String? description,
    DateTime? createdAt,
  }) {
    return Book(
      id: id ?? this.id,
      title: title ?? this.title,
      author: author ?? this.author,
      publisher: publisher ?? this.publisher,
      publishedDate: publishedDate ?? this.publishedDate,
      isbn: isbn ?? this.isbn,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      description: description ?? this.description,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'author': author,
      'publisher': publisher,
      'publishedDate': publishedDate,
      'isbn': isbn,
      'thumbnailUrl': thumbnailUrl,
      'description': description,
      'createdAt': createdAt?.toIso8601String(),
    };
  }

  factory Book.fromMap(Map<String, dynamic> map, {String? docId}) {
    return Book(
      id: docId ?? map['id'] as String? ?? '',
      title: map['title'] as String? ?? 'タイトル不明',
      author: map['author'] as String? ?? '著者不明',
      publisher: map['publisher'] as String?,
      publishedDate: map['publishedDate'] as String?,
      isbn: map['isbn'] as String?,
      thumbnailUrl: map['thumbnailUrl'] as String?,
      description: map['description'] as String?,
      createdAt: map['createdAt'] != null
          ? DateTime.tryParse(map['createdAt'] as String)
          : null,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Book && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
