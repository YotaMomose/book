import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/constants/firestore_paths.dart';
import '../../../core/exceptions/app_exception.dart';
import '../../../core/utils/date_utils.dart';
import '../../auth/application/auth_notifier.dart';
import '../../auth/data/auth_repository.dart';
import '../../delivery/data/delivery_repository.dart';
import '../../delivery/domain/delivery.dart';
import '../domain/review.dart';

abstract class ReviewRepository {
  Future<Delivery?> submitAndExchangeReview({
    required String bookId,
    required String text,
    required String bookTitle,
    required String bookAuthor,
    String? bookThumbnailUrl,
    String? bookIsbn,
    bool isSpoiler = false,
  });
  Future<int> getTodayExchangeCount();

  /// 広告視聴による感想受け取り（1日5回まで・朝4時リセット）
  Future<Delivery?> claimAdRewardReview();
  Future<int> getTodayAdRewardCount();
}

class FirestoreReviewRepository implements ReviewRepository {
  final FirebaseFirestore _firestore;
  final FirebaseFunctions _functions;
  final AuthRepository _authRepo;
  final DeliveryRepository _deliveryRepo;
  final Random _random;

  FirestoreReviewRepository({
    FirebaseFirestore? firestore,
    FirebaseFunctions? functions,
    required AuthRepository authRepo,
    required DeliveryRepository deliveryRepo,
    Random? random,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _functions = functions ?? FirebaseFunctions.instance,
        _authRepo = authRepo,
        _deliveryRepo = deliveryRepo,
        _random = random ?? Random();

  String get _uid => _authRepo.currentUid ?? 'mock_user_123';

  Future<int> _getTodayCount({
    required String countField,
    required String dateField,
  }) async {
    try {
      final userDoc = await _firestore.doc(FirestorePaths.userDoc(_uid)).get();
      if (!userDoc.exists || userDoc.data() == null) return 0;

      final data = userDoc.data()!;
      final lastDate = data[dateField] as String? ?? '';
      final todayStr = AppDateUtils.getEffectiveDateString();

      if (lastDate == todayStr) {
        return (data[countField] as num?)?.toInt() ?? 0;
      }
      return 0;
    } catch (_) {
      return 0;
    }
  }

  @override
  Future<int> getTodayExchangeCount() {
    return _getTodayCount(
      countField: 'exchangeCountToday',
      dateField: 'lastExchangeDate',
    );
  }

  @override
  Future<int> getTodayAdRewardCount() {
    return _getTodayCount(
      countField: 'adRewardCountToday',
      dateField: 'lastAdRewardDate',
    );
  }

  @override
  Future<Delivery?> submitAndExchangeReview({
    required String bookId,
    required String text,
    required String bookTitle,
    required String bookAuthor,
    String? bookThumbnailUrl,
    String? bookIsbn,
    bool isSpoiler = false,
  }) async {
    if (!Review.isValidLength(text)) {
      throw const ReviewException('感想は20文字以上2000文字以内で入力してください。');
    }

    final count = await getTodayExchangeCount();
    if (count >= AppConstants.maxDailyExchanges) {
      throw const ReviewExchangeLimitException();
    }

    try {
      final callable = _functions.httpsCallable('exchangeReview');
      final result = await callable.call({
        'bookId': bookId,
        'text': text,
        'bookTitle': bookTitle,
        'bookAuthor': bookAuthor,
        'bookThumbnailUrl': bookThumbnailUrl,
        'bookIsbn': bookIsbn,
        'isSpoiler': isSpoiler,
      });

      if (result.data != null && result.data['delivery'] != null) {
        final deliveryMap = Map<String, dynamic>.from(result.data['delivery'] as Map);
        return Delivery.fromMap(deliveryMap, docId: deliveryMap['id'] as String?);
      }
      return null;
    } catch (e) {
      debugPrint('Cloud Functions exchangeReview error: $e');
      return await _fallbackLocalExchange(
        bookId: bookId,
        text: text,
        bookTitle: bookTitle,
        bookAuthor: bookAuthor,
        bookThumbnailUrl: bookThumbnailUrl,
        bookIsbn: bookIsbn,
        isSpoiler: isSpoiler,
      );
    }
  }

  @override
  Future<Delivery?> claimAdRewardReview() async {
    final count = await getTodayAdRewardCount();
    if (count >= AppConstants.maxDailyAdRewards) {
      throw const AdRewardLimitException();
    }

    try {
      final callable = _functions.httpsCallable('claimAdRewardReview');
      final result = await callable.call();

      if (result.data != null && result.data['delivery'] != null) {
        final deliveryMap = Map<String, dynamic>.from(result.data['delivery'] as Map);
        return Delivery.fromMap(deliveryMap, docId: deliveryMap['id'] as String?);
      }
      return null;
    } catch (e) {
      debugPrint('Cloud Functions claimAdRewardReview error: $e');
      return await _fallbackLocalAdReward();
    }
  }

  Future<Delivery?> _fallbackLocalExchange({
    required String bookId,
    required String text,
    required String bookTitle,
    required String bookAuthor,
    String? bookThumbnailUrl,
    String? bookIsbn,
    bool isSpoiler = false,
  }) async {
    final now = DateTime.now();
    final todayStr = AppDateUtils.getEffectiveDateString(now);

    final reviewRef = _firestore.collection(FirestorePaths.reviews).doc();
    await reviewRef.set({
      'id': reviewRef.id,
      'uid': _uid,
      'bookId': bookId,
      'text': text,
      'bookTitle': bookTitle,
      'bookAuthor': bookAuthor,
      'bookThumbnailUrl': bookThumbnailUrl,
      'bookIsbn': bookIsbn,
      'createdAt': FieldValue.serverTimestamp(),
      'isActive': true,
      'isSpoiler': isSpoiler,
    });

    final currentCount = await getTodayExchangeCount();
    await _firestore.doc(FirestorePaths.userDoc(_uid)).set({
      'exchangeCountToday': currentCount + 1,
      'lastExchangeDate': todayStr,
    }, SetOptions(merge: true));

    return await _pickAndSaveRandomDelivery(DeliveryType.exchange, now);
  }

  Future<Delivery?> _fallbackLocalAdReward() async {
    final now = DateTime.now();
    final delivery = await _pickAndSaveRandomDelivery(DeliveryType.adReward, now);
    if (delivery == null) return null;

    final todayStr = AppDateUtils.getEffectiveDateString(now);
    final currentCount = await getTodayAdRewardCount();
    await _firestore.doc(FirestorePaths.userDoc(_uid)).set({
      'adRewardCountToday': currentCount + 1,
      'lastAdRewardDate': todayStr,
    }, SetOptions(merge: true));

    return delivery;
  }

  /// 他者の有効な感想から、未受け取りのものを優先してランダムに1件配信・保存する
  Future<Delivery?> _pickAndSaveRandomDelivery(DeliveryType type, DateTime now) async {
    final deliveries = await _deliveryRepo.getDeliveryHistory();
    final deliveredIds = deliveries.map((d) => d.reviewId).toSet();

    final snapshot = await _firestore
        .collection(FirestorePaths.reviews)
        .where('isActive', isEqualTo: true)
        .limit(50)
        .get();

    final otherReviews = snapshot.docs.where((doc) {
      final data = doc.data();
      return data['uid'] != _uid && !deliveredIds.contains(doc.id);
    }).toList();

    if (otherReviews.isEmpty) return null;

    final chosen = otherReviews[_random.nextInt(otherReviews.length)];
    final cData = chosen.data();

    final delivery = Delivery(
      id: '${now.millisecondsSinceEpoch}_${chosen.id}',
      reviewId: chosen.id,
      type: type,
      deliveredAt: now,
      reviewText: cData['text'] as String? ?? '',
      isSpoiler: cData['isSpoiler'] as bool? ?? false,
      bookId: cData['bookId'] as String? ?? '',
      bookTitle: cData['bookTitle'] as String? ?? 'タイトル不明',
      bookAuthor: cData['bookAuthor'] as String? ?? '著者不明',
      bookThumbnailUrl: cData['bookThumbnailUrl'] as String?,
      bookIsbn: cData['bookIsbn'] as String?,
    );

    await _deliveryRepo.saveDelivery(delivery);
    return delivery;
  }
}

/// モックリポジトリ
class MockReviewRepository implements ReviewRepository {
  int _todayExchangeCount = 1;
  String _lastExchangeDate = AppDateUtils.getEffectiveDateString();
  int _todayAdRewardCount = 0;
  String _lastAdRewardDate = AppDateUtils.getEffectiveDateString();

  final DeliveryRepository _deliveryRepo;
  final DateTime Function() _nowProvider;

  MockReviewRepository({
    required DeliveryRepository deliveryRepo,
    DateTime Function()? nowProvider,
  })  : _deliveryRepo = deliveryRepo,
        _nowProvider = nowProvider ?? DateTime.now;

  static final List<_MockSampleReview> _samplePool = [
    _MockSampleReview(
      reviewId: 'mock_rev_ginga',
      bookId: 'mock_book_銀河鉄道の夜',
      bookTitle: '銀河鉄道の夜',
      bookAuthor: '宮沢 賢治',
      bookIsbn: '9784101092058',
      reviewText: '旅情あふれる描写と、登場人物たちの細やかな心の機微に強く引き込まれました。日常に疲れた時にふと読み返したくなる一冊です。',
      isSpoiler: false,
    ),
    _MockSampleReview(
      reviewId: 'mock_rev_hashire',
      bookId: 'mock_book_走れメロス',
      bookTitle: '走れメロス',
      bookAuthor: '太宰 治',
      bookIsbn: '9784101006055',
      reviewText: '学生時代に教科書で読んだ時とはまったく違う重みがありました。信じることと裏切らないことの強さをストレートに思い出させてくれます。',
      isSpoiler: false,
    ),
    _MockSampleReview(
      reviewId: 'mock_rev_norway',
      bookId: 'mock_book_ノルウェイの森',
      bookTitle: 'ノルウェイの森',
      bookAuthor: '村上 春樹',
      bookIsbn: '9784062748681',
      reviewText: '静かな喪失感のなかに、若い頃の不器用な優しさが丁寧に描かれていて、雨の日にコーヒーを飲みながらじっくり味わいたくなる作品でした。',
      isSpoiler: false,
    ),
    _MockSampleReview(
      reviewId: 'mock_rev_botchan',
      bookId: 'mock_book_坊っちゃん',
      bookTitle: '坊っちゃん',
      bookAuthor: '夏目 漱石',
      bookIsbn: '9784101010038',
      reviewText: 'テンポの良い会話と皮肉の効いたユーモアで一気に読めました。まっすぐすぎて損ばかりする主人公が不思議と愛おしくなります。',
      isSpoiler: false,
    ),
    _MockSampleReview(
      reviewId: 'mock_rev_yogisha',
      bookId: 'mock_book_容疑者Xの献身',
      bookTitle: '容疑者Xの献身',
      bookAuthor: '東野 圭吾',
      bookIsbn: '9784167110123',
      reviewText: '最後の最後で石神の計画の全貌が明らかになった瞬間、論理を超えた深い愛に胸が締め付けられました。結末の慟哭のシーンが忘れられません。',
      isSpoiler: true,
    ),
    _MockSampleReview(
      reviewId: 'mock_rev_konbini',
      bookId: 'mock_book_コンビニ人間',
      bookTitle: 'コンビニ人間',
      bookAuthor: '村田 沙耶香',
      bookIsbn: '9784167911300',
      reviewText: '「普通」とは何かをユーモラスかつ鋭く問いかけてくる一冊。読み終えたあと、自分が当たり前だと思っていた価値観が少し揺らぎます。',
      isSpoiler: false,
    ),
  ];

  void _syncDatesIfNeeded() {
    final todayStr = AppDateUtils.getEffectiveDateString(_nowProvider());
    if (_lastExchangeDate != todayStr) {
      _lastExchangeDate = todayStr;
      _todayExchangeCount = 0;
    }
    if (_lastAdRewardDate != todayStr) {
      _lastAdRewardDate = todayStr;
      _todayAdRewardCount = 0;
    }
  }

  @override
  Future<int> getTodayExchangeCount() async {
    _syncDatesIfNeeded();
    return _todayExchangeCount;
  }

  @override
  Future<int> getTodayAdRewardCount() async {
    _syncDatesIfNeeded();
    return _todayAdRewardCount;
  }

  @override
  Future<Delivery?> submitAndExchangeReview({
    required String bookId,
    required String text,
    required String bookTitle,
    required String bookAuthor,
    String? bookThumbnailUrl,
    String? bookIsbn,
    bool isSpoiler = false,
  }) async {
    if (!Review.isValidLength(text)) {
      throw const ReviewException('感想は20文字以上2000文字以内で入力してください。');
    }
    _syncDatesIfNeeded();
    if (_todayExchangeCount >= AppConstants.maxDailyExchanges) {
      throw const ReviewExchangeLimitException();
    }

    _todayExchangeCount++;
    await Future.delayed(const Duration(milliseconds: 300));

    final sampleDelivery = await _createNextMockDelivery(DeliveryType.exchange);
    await _deliveryRepo.saveDelivery(sampleDelivery);
    return sampleDelivery;
  }

  @override
  Future<Delivery?> claimAdRewardReview() async {
    _syncDatesIfNeeded();
    if (_todayAdRewardCount >= AppConstants.maxDailyAdRewards) {
      throw const AdRewardLimitException();
    }

    _todayAdRewardCount++;
    await Future.delayed(const Duration(milliseconds: 250));

    final sampleDelivery = await _createNextMockDelivery(DeliveryType.adReward);
    await _deliveryRepo.saveDelivery(sampleDelivery);
    return sampleDelivery;
  }

  Future<Delivery> _createNextMockDelivery(DeliveryType type) async {
    final history = await _deliveryRepo.getDeliveryHistory();
    final deliveredIds = history.map((d) => d.reviewId).toSet();

    final unseen = _samplePool.where((s) => !deliveredIds.contains(s.reviewId)).toList();
    final chosen = unseen.isNotEmpty
        ? unseen.first
        : _samplePool[(_todayExchangeCount + _todayAdRewardCount) % _samplePool.length];

    final now = _nowProvider();
    return Delivery(
      id: 'mock_del_${now.millisecondsSinceEpoch}_${chosen.reviewId}',
      reviewId: chosen.reviewId,
      type: type,
      deliveredAt: now,
      reviewText: chosen.reviewText,
      isSpoiler: chosen.isSpoiler,
      bookId: chosen.bookId,
      bookTitle: chosen.bookTitle,
      bookAuthor: chosen.bookAuthor,
      bookThumbnailUrl: AppConstants.getDirectCoverUrlByIsbn(chosen.bookIsbn),
      bookIsbn: chosen.bookIsbn,
    );
  }
}

class _MockSampleReview {
  final String reviewId;
  final String bookId;
  final String bookTitle;
  final String bookAuthor;
  final String bookIsbn;
  final String reviewText;
  final bool isSpoiler;

  const _MockSampleReview({
    required this.reviewId,
    required this.bookId,
    required this.bookTitle,
    required this.bookAuthor,
    required this.bookIsbn,
    required this.reviewText,
    required this.isSpoiler,
  });
}

final reviewRepositoryProvider = Provider<ReviewRepository>((ref) {
  final authRepo = ref.watch(authRepositoryProvider);
  final deliveryRepo = ref.watch(deliveryRepositoryProvider);

  try {
    return FirestoreReviewRepository(authRepo: authRepo, deliveryRepo: deliveryRepo);
  } catch (_) {
    return MockReviewRepository(deliveryRepo: deliveryRepo);
  }
});
