import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../delivery/domain/delivery.dart';
import '../data/ad_service.dart';
import '../data/review_repository.dart';

/// 本日の感想交換回数 Provider
final todayExchangeCountProvider = FutureProvider.autoDispose<int>((ref) async {
  final repo = ref.watch(reviewRepositoryProvider);
  return repo.getTodayExchangeCount();
});

/// 本日の広告視聴による感想受け取り回数 Provider
final todayAdRewardCountProvider = FutureProvider.autoDispose<int>((ref) async {
  final repo = ref.watch(reviewRepositoryProvider);
  return repo.getTodayAdRewardCount();
});

/// 広告視聴による感想受け取りの結果
class AdRewardClaimResult {
  final bool adCompleted;
  final Delivery? delivery;

  const AdRewardClaimResult({
    required this.adCompleted,
    this.delivery,
  });
}

/// 感想交換・広告リワード処理 Notifier（Riverpod 3.x AsyncNotifier）
class ReviewExchangeNotifier extends AsyncNotifier<Delivery?> {
  @override
  FutureOr<Delivery?> build() => null;

  Future<Delivery?> submitReviewAndExchange({
    required String bookId,
    required String text,
    required String bookTitle,
    required String bookAuthor,
    String? bookThumbnailUrl,
    String? bookIsbn,
    bool isSpoiler = false,
  }) async {
    state = const AsyncValue.loading();
    try {
      final repo = ref.read(reviewRepositoryProvider);
      final delivery = await repo.submitAndExchangeReview(
        bookId: bookId,
        text: text,
        bookTitle: bookTitle,
        bookAuthor: bookAuthor,
        bookThumbnailUrl: bookThumbnailUrl,
        bookIsbn: bookIsbn,
        isSpoiler: isSpoiler,
      );

      state = AsyncValue.data(delivery);
      // 交換回数キャッシュを更新
      ref.invalidate(todayExchangeCountProvider);
      return delivery;
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  /// リワード広告を視聴し、完了した場合に誰かの感想を1つ受け取る
  Future<AdRewardClaimResult> watchAdAndClaimReview() async {
    final adService = ref.read(adServiceProvider);
    final watched = await adService.showRewardedAd();
    if (!watched) {
      return const AdRewardClaimResult(adCompleted: false);
    }

    state = const AsyncValue.loading();
    try {
      final repo = ref.read(reviewRepositoryProvider);
      final delivery = await repo.claimAdRewardReview();

      state = AsyncValue.data(delivery);
      ref.invalidate(todayAdRewardCountProvider);
      return AdRewardClaimResult(adCompleted: true, delivery: delivery);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  void reset() {
    state = const AsyncValue.data(null);
  }
}

final reviewExchangeNotifierProvider =
    AsyncNotifierProvider<ReviewExchangeNotifier, Delivery?>(() {
  return ReviewExchangeNotifier();
});
