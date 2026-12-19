import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/constants/firestore_paths.dart';
import '../../../core/utils/date_utils.dart';
import '../../auth/application/auth_notifier.dart';
import '../../auth/data/auth_repository.dart';
import '../domain/delivery.dart';

abstract class DeliveryRepository {
  Future<Delivery?> getDailyDelivery();
  Future<List<Delivery>> getDeliveryHistory({bool favoritesOnly = false});
  Future<void> toggleFavorite(String deliveryId, bool isFavorite);
  Future<void> saveDelivery(Delivery delivery);
}

class FirestoreDeliveryRepository implements DeliveryRepository {
  final FirebaseFirestore _firestore;
  final FirebaseFunctions _functions;
  final AuthRepository _authRepo;

  FirestoreDeliveryRepository({
    FirebaseFirestore? firestore,
    FirebaseFunctions? functions,
    required AuthRepository authRepo,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _functions = functions ?? FirebaseFunctions.instance,
        _authRepo = authRepo;

  String get _uid => _authRepo.currentUid ?? 'mock_user_123';

  @override
  Future<Delivery?> getDailyDelivery() async {
    try {
      final todayStr = AppDateUtils.getEffectiveDateString();
      final querySnapshot = await _firestore
          .collection(FirestorePaths.deliveriesCollection(_uid))
          .where('type', isEqualTo: DeliveryType.daily.code)
          .orderBy('deliveredAt', descending: true)
          .limit(1)
          .get();

      if (querySnapshot.docs.isNotEmpty) {
        final latest = Delivery.fromMap(
          querySnapshot.docs.first.data(),
          docId: querySnapshot.docs.first.id,
        );
        if (AppDateUtils.getEffectiveDateString(latest.deliveredAt) == todayStr) {
          return latest;
        }
      }

      try {
        final callable = _functions.httpsCallable('getDailyReview');
        final result = await callable.call();
        if (result.data != null && result.data['delivery'] != null) {
          final deliveryMap = Map<String, dynamic>.from(result.data['delivery'] as Map);
          return Delivery.fromMap(deliveryMap, docId: deliveryMap['id'] as String?);
        }
      } catch (cfError) {
        debugPrint('Cloud Functions getDailyReview error: $cfError');
        return await _fallbackLocalDailyDelivery();
      }

      return null;
    } catch (e) {
      debugPrint('getDailyDelivery error: $e');
      return await _fallbackLocalDailyDelivery();
    }
  }

  Future<Delivery?> _fallbackLocalDailyDelivery() async {
    try {
      final reviewsSnapshot = await _firestore
          .collection(FirestorePaths.reviews)
          .where('isActive', isEqualTo: true)
          .limit(10)
          .get();

      final otherReviews = reviewsSnapshot.docs
          .where((doc) => doc.data()['uid'] != _uid)
          .toList();

      if (otherReviews.isEmpty) return null;

      final chosen = otherReviews.first;
      final data = chosen.data();

      final delivery = Delivery(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        reviewId: chosen.id,
        type: DeliveryType.daily,
        deliveredAt: DateTime.now(),
        reviewText: data['text'] as String? ?? '',
        isSpoiler: data['isSpoiler'] as bool? ?? false,
        bookId: data['bookId'] as String? ?? '',
        bookTitle: data['bookTitle'] as String? ?? 'タイトル不明',
        bookAuthor: data['bookAuthor'] as String? ?? '著者不明',
        bookThumbnailUrl: data['bookThumbnailUrl'] as String?,
        bookIsbn: data['bookIsbn'] as String?,
      );

      await saveDelivery(delivery);
      return delivery;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<List<Delivery>> getDeliveryHistory({bool favoritesOnly = false}) async {
    try {
      Query<Map<String, dynamic>> query = _firestore
          .collection(FirestorePaths.deliveriesCollection(_uid))
          .orderBy('deliveredAt', descending: true);

      if (favoritesOnly) {
        query = query.where('isFavorite', isEqualTo: true);
      } else {
        query = query.limit(AppConstants.maxStoredDeliveries);
      }

      final snapshot = await query.get();
      return snapshot.docs
          .map((doc) => Delivery.fromMap(doc.data(), docId: doc.id))
          .toList();
    } catch (e) {
      debugPrint('getDeliveryHistory error: $e');
      return [];
    }
  }

  @override
  Future<void> toggleFavorite(String deliveryId, bool isFavorite) async {
    try {
      await _firestore
          .doc(FirestorePaths.deliveryDoc(_uid, deliveryId))
          .update({'isFavorite': isFavorite});
    } catch (e) {
      debugPrint('toggleFavorite error: $e');
    }
  }

  @override
  Future<void> saveDelivery(Delivery delivery) async {
    try {
      await _firestore
          .doc(FirestorePaths.deliveryDoc(_uid, delivery.id))
          .set(delivery.toMap());
    } catch (e) {
      debugPrint('saveDelivery error: $e');
    }
  }
}

/// モックリポジトリ（初期デモ・テスト用）
class MockDeliveryRepository implements DeliveryRepository {
  final List<Delivery> _deliveries = [
    Delivery(
      id: 'demo_1',
      reviewId: 'rev_1',
      type: DeliveryType.daily,
      isFavorite: false,
      deliveredAt: DateTime.now(),
      reviewText: '深夜の静けさの中でこの本を開いた時、普段見過ごしていた日常の温もりに気づかされました。言葉一つひとつが心に染み渡ります。',
      bookId: 'book_demo_1',
      bookTitle: '夜は短し歩けよ乙女',
      bookAuthor: '森見 登美彦',
      // 実在する高画質表紙画像URL
      bookThumbnailUrl: AppConstants.getDirectCoverUrlByIsbn('9784043878024'),
      bookIsbn: '9784043878024',
    ),
  ];

  @override
  Future<Delivery?> getDailyDelivery() async {
    await Future.delayed(const Duration(milliseconds: 200));
    return _deliveries.isNotEmpty ? _deliveries.first : null;
  }

  @override
  Future<List<Delivery>> getDeliveryHistory({bool favoritesOnly = false}) async {
    await Future.delayed(const Duration(milliseconds: 150));
    if (favoritesOnly) {
      return _deliveries.where((d) => d.isFavorite).toList();
    }
    return List.from(_deliveries);
  }

  @override
  Future<void> toggleFavorite(String deliveryId, bool isFavorite) async {
    final idx = _deliveries.indexWhere((d) => d.id == deliveryId);
    if (idx != -1) {
      _deliveries[idx] = _deliveries[idx].copyWith(isFavorite: isFavorite);
    }
  }

  @override
  Future<void> saveDelivery(Delivery delivery) async {
    _deliveries.insert(0, delivery);
  }
}

final deliveryRepositoryProvider = Provider<DeliveryRepository>((ref) {
  final authRepo = ref.watch(authRepositoryProvider);
  try {
    return FirestoreDeliveryRepository(authRepo: authRepo);
  } catch (_) {
    return MockDeliveryRepository();
  }
});
