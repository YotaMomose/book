import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/constants/firestore_paths.dart';
import '../../auth/application/auth_notifier.dart';
import '../../auth/data/auth_repository.dart';
import '../domain/user_book.dart';

abstract class BookshelfRepository {
  Future<List<UserBook>> getUserBooks({ReadingStatus? statusFilter});
  Future<UserBook?> getUserBook(String bookId);
  Future<void> addUserBook(UserBook userBook);
  Future<void> updateStatus(String bookId, ReadingStatus status);
  Future<void> updateReviewText(String bookId, String reviewText);
  Future<void> updateReview({
    required String bookId,
    required String reviewText,
    bool isPublic = false,
    bool isSpoiler = false,
  });
  Future<void> removeUserBook(String bookId);
}

class FirestoreBookshelfRepository implements BookshelfRepository {
  final FirebaseFirestore _firestore;
  final AuthRepository _authRepo;

  FirestoreBookshelfRepository({
    FirebaseFirestore? firestore,
    required AuthRepository authRepo,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _authRepo = authRepo;

  String get _uid => _authRepo.currentUid ?? 'mock_user_123';

  @override
  Future<List<UserBook>> getUserBooks({ReadingStatus? statusFilter}) async {
    try {
      Query<Map<String, dynamic>> query = _firestore
          .collection(FirestorePaths.userBooksCollection(_uid))
          .orderBy('updatedAt', descending: true);

      if (statusFilter != null) {
        query = query.where('status', isEqualTo: statusFilter.code);
      }

      final snapshot = await query.get();
      return snapshot.docs
          .map((doc) => UserBook.fromMap(doc.data(), docId: doc.id))
          .toList();
    } catch (e) {
      debugPrint('getUserBooks error: $e');
      return [];
    }
  }

  @override
  Future<UserBook?> getUserBook(String bookId) async {
    try {
      final doc = await _firestore.doc(FirestorePaths.userBookDoc(_uid, bookId)).get();
      if (!doc.exists || doc.data() == null) return null;
      return UserBook.fromMap(doc.data()!, docId: doc.id);
    } catch (e) {
      debugPrint('getUserBook error: $e');
      return null;
    }
  }

  @override
  Future<void> addUserBook(UserBook userBook) async {
    try {
      await _firestore
          .doc(FirestorePaths.userBookDoc(_uid, userBook.bookId))
          .set(userBook.toMap());
    } catch (e) {
      debugPrint('addUserBook error: $e');
    }
  }

  @override
  Future<void> updateStatus(String bookId, ReadingStatus status) async {
    try {
      final updates = <String, dynamic>{
        'status': status.code,
        'updatedAt': DateTime.now().toIso8601String(),
      };
      if (status == ReadingStatus.reading) {
        updates['startDate'] = DateTime.now().toIso8601String();
      } else if (status == ReadingStatus.finished) {
        updates['finishDate'] = DateTime.now().toIso8601String();
      }

      await _firestore
          .doc(FirestorePaths.userBookDoc(_uid, bookId))
          .update(updates);
    } catch (e) {
      debugPrint('updateStatus error: $e');
    }
  }

  @override
  Future<void> updateReviewText(String bookId, String reviewText) async {
    await updateReview(bookId: bookId, reviewText: reviewText);
  }

  @override
  Future<void> updateReview({
    required String bookId,
    required String reviewText,
    bool isPublic = false,
    bool isSpoiler = false,
  }) async {
    try {
      await _firestore
          .doc(FirestorePaths.userBookDoc(_uid, bookId))
          .update({
        'reviewText': reviewText,
        'isPublic': isPublic,
        'isSpoiler': isSpoiler,
        'updatedAt': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      debugPrint('updateReview error: $e');
    }
  }

  @override
  Future<void> removeUserBook(String bookId) async {
    try {
      await _firestore
          .doc(FirestorePaths.userBookDoc(_uid, bookId))
          .delete();
    } catch (e) {
      debugPrint('removeUserBook error: $e');
    }
  }
}

/// モック本棚リポジトリ
class MockBookshelfRepository implements BookshelfRepository {
  final List<UserBook> _books = [
    UserBook(
      id: 'demo_b1',
      uid: 'mock_user_123',
      bookId: '9784101001012',
      status: ReadingStatus.finished,
      bookTitle: 'こころ',
      bookAuthor: '夏目 漱石',
      // 実在する高画質表紙画像URL
      bookThumbnailUrl: AppConstants.getDirectCoverUrlByIsbn('9784101001012'),
      bookIsbn: '9784101001012',
      reviewText: '人間の内面を描き切った近代文学の傑作。',
      createdAt: DateTime.now().subtract(const Duration(days: 5)),
      updatedAt: DateTime.now().subtract(const Duration(days: 1)),
      finishDate: DateTime.now().subtract(const Duration(days: 1)),
    ),
    UserBook(
      id: 'demo_b2',
      uid: 'mock_user_123',
      bookId: '9784167158057',
      status: ReadingStatus.reading,
      bookTitle: 'ノルウェイの森',
      bookAuthor: '村上 春樹',
      // 実在する高画質表紙画像URL
      bookThumbnailUrl: AppConstants.getDirectCoverUrlByIsbn('9784167158057'),
      bookIsbn: '9784167158057',
      createdAt: DateTime.now().subtract(const Duration(days: 2)),
      updatedAt: DateTime.now(),
      startDate: DateTime.now().subtract(const Duration(days: 2)),
    ),
  ];

  @override
  Future<List<UserBook>> getUserBooks({ReadingStatus? statusFilter}) async {
    await Future.delayed(const Duration(milliseconds: 150));
    if (statusFilter != null) {
      return _books.where((b) => b.status == statusFilter).toList();
    }
    return List.from(_books);
  }

  @override
  Future<UserBook?> getUserBook(String bookId) async {
    final idx = _books.indexWhere((b) => b.bookId == bookId);
    return idx != -1 ? _books[idx] : null;
  }

  @override
  Future<void> addUserBook(UserBook userBook) async {
    final idx = _books.indexWhere((b) => b.bookId == userBook.bookId);
    if (idx != -1) {
      _books[idx] = userBook;
    } else {
      _books.insert(0, userBook);
    }
  }

  @override
  Future<void> updateStatus(String bookId, ReadingStatus status) async {
    final idx = _books.indexWhere((b) => b.bookId == bookId);
    if (idx != -1) {
      _books[idx] = _books[idx].copyWith(status: status, updatedAt: DateTime.now());
    }
  }

  @override
  Future<void> updateReviewText(String bookId, String reviewText) async {
    await updateReview(bookId: bookId, reviewText: reviewText);
  }

  @override
  Future<void> updateReview({
    required String bookId,
    required String reviewText,
    bool isPublic = false,
    bool isSpoiler = false,
  }) async {
    final idx = _books.indexWhere((b) => b.bookId == bookId);
    if (idx != -1) {
      _books[idx] = _books[idx].copyWith(
        reviewText: reviewText,
        isPublic: isPublic,
        isSpoiler: isSpoiler,
        updatedAt: DateTime.now(),
      );
    }
  }

  @override
  Future<void> removeUserBook(String bookId) async {
    _books.removeWhere((b) => b.bookId == bookId);
  }
}

final bookshelfRepositoryProvider = Provider<BookshelfRepository>((ref) {
  final authRepo = ref.watch(authRepositoryProvider);
  try {
    return FirestoreBookshelfRepository(authRepo: authRepo);
  } catch (_) {
    return MockBookshelfRepository();
  }
});
