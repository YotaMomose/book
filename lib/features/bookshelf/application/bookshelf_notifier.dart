import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../shared/domain/book.dart';
import '../../auth/application/auth_notifier.dart';
import '../data/bookshelf_repository.dart';
import '../domain/user_book.dart';

/// 選択されている本棚タブフィルター（null = すべて）
class BookshelfFilterNotifier extends Notifier<ReadingStatus?> {
  @override
  ReadingStatus? build() => null;

  void setFilter(ReadingStatus? filter) => state = filter;
}

final bookshelfFilterProvider = NotifierProvider<BookshelfFilterNotifier, ReadingStatus?>(() {
  return BookshelfFilterNotifier();
});

/// 本棚内検索クエリ Notifier
class BookshelfSearchQueryNotifier extends Notifier<String> {
  @override
  String build() => '';

  void setQuery(String query) => state = query;

  void clear() => state = '';
}

final bookshelfSearchQueryProvider = NotifierProvider<BookshelfSearchQueryNotifier, String>(() {
  return BookshelfSearchQueryNotifier();
});

/// ひらがな・カタカナ・全角半角を正規化して検索しやすい文字列に変換
String _normalizeForSearch(String input) {
  final buffer = StringBuffer();
  for (final rune in input.toLowerCase().runes) {
    if (rune >= 0x30A1 && rune <= 0x30F6) {
      // カタカナ -> ひらがな
      buffer.writeCharCode(rune - 0x60);
    } else if (rune >= 0xFF01 && rune <= 0xFF5E) {
      // 全角英数記号 -> 半角
      buffer.writeCharCode(rune - 0xFEE0);
    } else if (rune == 0x3000) {
      // 全角スペース -> 半角スペース
      buffer.writeCharCode(0x20);
    } else {
      buffer.writeCharCode(rune);
    }
  }
  return buffer.toString();
}

/// 検索クエリ（スペース区切りAND検索・ひらがな/カタカナ・全角/半角・ISBNハイフン無視）で本棚を絞り込む
List<UserBook> filterUserBooks(List<UserBook> books, String query) {
  final normalizedQuery = _normalizeForSearch(query).trim();
  if (normalizedQuery.isEmpty) return books;

  final terms = normalizedQuery.split(RegExp(r'\s+')).where((t) => t.isNotEmpty).toList();
  if (terms.isEmpty) return books;

  return books.where((book) {
    final title = _normalizeForSearch(book.bookTitle);
    final author = _normalizeForSearch(book.bookAuthor);
    final review = _normalizeForSearch(book.reviewText ?? '');
    final isbn = (book.bookIsbn ?? '').replaceAll(RegExp(r'[\s\-]'), '').toLowerCase();

    return terms.every((term) {
      final cleanTerm = term.replaceAll('-', '');
      return title.contains(term) ||
          author.contains(term) ||
          review.contains(term) ||
          (cleanTerm.isNotEmpty && isbn.contains(cleanTerm));
    });
  }).toList();
}

/// 本棚状態 Notifier（Riverpod 3.x AsyncNotifier）
class BookshelfNotifier extends AsyncNotifier<List<UserBook>> {
  @override
  FutureOr<List<UserBook>> build() async {
    final repository = ref.watch(bookshelfRepositoryProvider);
    final filter = ref.watch(bookshelfFilterProvider);
    return await repository.getUserBooks(statusFilter: filter);
  }

  Future<void> fetchBooks() async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final repository = ref.read(bookshelfRepositoryProvider);
      final filter = ref.read(bookshelfFilterProvider);
      return await repository.getUserBooks(statusFilter: filter);
    });
  }

  Future<void> addBook(
    Book book, {
    required ReadingStatus status,
    BookSource source = BookSource.manual,
  }) async {
    final uid = ref.read(authRepositoryProvider).currentUid ?? 'mock_user_123';
    final now = DateTime.now();

    final userBook = UserBook(
      id: book.id,
      uid: uid,
      bookId: book.id,
      status: status,
      source: source,
      startDate: status == ReadingStatus.reading ? now : null,
      finishDate: status == ReadingStatus.finished ? now : null,
      createdAt: now,
      updatedAt: now,
      bookTitle: book.title,
      bookAuthor: book.author,
      bookThumbnailUrl: book.thumbnailUrl,
      bookIsbn: book.isbn,
    );

    // 楽観的更新
    final current = state.value ?? [];
    state = AsyncValue.data([userBook, ...current.where((b) => b.bookId != book.id)]);

    try {
      final repository = ref.read(bookshelfRepositoryProvider);
      await repository.addUserBook(userBook);
    } catch (_) {
      await fetchBooks();
    }
  }

  Future<void> updateStatus(String bookId, ReadingStatus newStatus) async {
    final current = state.value ?? [];
    state = AsyncValue.data(
      current.map((b) => b.bookId == bookId ? b.copyWith(status: newStatus, updatedAt: DateTime.now()) : b).toList(),
    );

    try {
      final repository = ref.read(bookshelfRepositoryProvider);
      await repository.updateStatus(bookId, newStatus);
    } catch (_) {
      await fetchBooks();
    }
  }

  Future<void> removeBook(String bookId) async {
    final current = state.value ?? [];
    state = AsyncValue.data(current.where((b) => b.bookId != bookId).toList());

    try {
      final repository = ref.read(bookshelfRepositoryProvider);
      await repository.removeUserBook(bookId);
    } catch (_) {
      await fetchBooks();
    }
  }

  Future<void> updateReviewText(String bookId, String text) async {
    await updateReview(bookId: bookId, text: text);
  }

  Future<void> updateReview({
    required String bookId,
    required String text,
    bool isPublic = false,
    bool isSpoiler = false,
  }) async {
    final current = state.value ?? [];
    state = AsyncValue.data(
      current.map((b) => b.bookId == bookId
          ? b.copyWith(
              reviewText: text,
              isPublic: isPublic,
              isSpoiler: isSpoiler,
              updatedAt: DateTime.now(),
            )
          : b).toList(),
    );

    try {
      final repository = ref.read(bookshelfRepositoryProvider);
      await repository.updateReview(
        bookId: bookId,
        reviewText: text,
        isPublic: isPublic,
        isSpoiler: isSpoiler,
      );
    } catch (_) {
      await fetchBooks();
    }
  }
}

final bookshelfNotifierProvider = AsyncNotifierProvider<BookshelfNotifier, List<UserBook>>(() {
  return BookshelfNotifier();
});
