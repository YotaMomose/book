import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/presentation/widgets/book_cover_image.dart';
import '../../../shared/presentation/widgets/loading_indicator.dart';
import '../../bookshelf/application/bookshelf_notifier.dart';
import '../application/review_exchange_notifier.dart';

class ExchangeScreen extends ConsumerStatefulWidget {
  const ExchangeScreen({super.key});

  @override
  ConsumerState<ExchangeScreen> createState() => _ExchangeScreenState();
}

class _ExchangeScreenState extends ConsumerState<ExchangeScreen> {
  bool _isClaimingAd = false;

  Future<void> _handleWatchAdAndClaim() async {
    if (_isClaimingAd) return;
    setState(() => _isClaimingAd = true);

    try {
      final result = await ref
          .read(reviewExchangeNotifierProvider.notifier)
          .watchAdAndClaimReview();

      if (!mounted) return;
      if (!result.adCompleted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('広告の視聴がキャンセルされました。感想は受け取れませんでした。'),
          ),
        );
        return;
      }

      context.push('/exchange/result?source=ad', extra: result.delivery);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('$e'),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isClaimingAd = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final exchangeCountAsync = ref.watch(todayExchangeCountProvider);
    final adRewardCountAsync = ref.watch(todayAdRewardCountProvider);
    final bookshelfAsync = ref.watch(bookshelfNotifierProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('感想交換'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surfaceSecondary,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: const BoxDecoration(
                      color: AppColors.surface,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.swap_calls_rounded, color: AppColors.primary),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        Text(
                          '感想を贈ると、感想が届く',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          '本の感想を投稿すると、誰かが書いた別の本の感想を受け取れます（完全匿名）。',
                          style: TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.4),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            exchangeCountAsync.when(
              data: (count) {
                final remaining = AppConstants.maxDailyExchanges - count;
                final isLimitReached = remaining <= 0;

                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  decoration: BoxDecoration(
                    color: isLimitReached ? AppColors.surfaceSecondary : AppColors.surface,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isLimitReached ? Icons.lock_clock_rounded : Icons.check_circle_rounded,
                        color: isLimitReached ? AppColors.textTertiary : AppColors.success,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Text(
                        '本日の感想交換: $count / ${AppConstants.maxDailyExchanges} 回',
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                      ),
                      const Spacer(),
                      Text(
                        isLimitReached ? '上限に達しました' : 'あと $remaining 回可能',
                        style: TextStyle(
                          fontSize: 12,
                          color: isLimitReached ? AppColors.textTertiary : AppColors.primary,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                );
              },
              loading: () => const SizedBox.shrink(),
              error: (err, stack) => const SizedBox.shrink(),
            ),
            const SizedBox(height: 16),

            // 広告を見て誰かの感想をGETするカード（1日5回まで）
            _buildAdRewardCard(adRewardCountAsync),
            const SizedBox(height: 24),

            const Text(
              'どの本の感想を書きますか？',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),

            bookshelfAsync.when(
              data: (books) {
                if (books.isEmpty) {
                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      children: [
                        const Text(
                          '本棚に本がありません',
                          style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: () => context.push('/bookshelf/add'),
                          icon: const Icon(Icons.add_rounded, size: 18),
                          label: const Text('新しい本を登録する'),
                        ),
                      ],
                    ),
                  );
                }

                return Column(
                  children: [
                    ListView.separated(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: books.length,
                      separatorBuilder: (context, index) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final book = books[index];
                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          leading: BookCoverImage(
                            imageUrl: book.bookThumbnailUrl,
                            title: book.bookTitle,
                            width: 44,
                            height: 60,
                          ),
                          title: Text(
                            book.bookTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(
                            '${book.bookAuthor} • ${book.status.label}',
                            maxLines: 1,
                            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                          ),
                          trailing: const Icon(Icons.edit_note_rounded, color: AppColors.primary),
                          onTap: () {
                            context.push('/exchange/submit/${book.bookId}');
                          },
                        );
                      },
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: () => context.push('/bookshelf/add'),
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('他の本を登録して書く'),
                    ),
                  ],
                );
              },
              loading: () => const LoadingIndicator(message: '本棚を読み込み中...'),
              error: (e, _) => Text('エラー: $e'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAdRewardCard(AsyncValue<int> adRewardCountAsync) {
    final count = adRewardCountAsync.value ?? 0;
    final remaining = (AppConstants.maxDailyAdRewards - count).clamp(0, AppConstants.maxDailyAdRewards);
    final isLimitReached = remaining <= 0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.accentLight.withValues(alpha: 0.3),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.ondemand_video_rounded, color: AppColors.primary, size: 20),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '広告を見て誰かの感想をGET',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      '広告を視聴すると、感想を書かなくてもランダムに1つ受け取れます。',
                      style: TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.4),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.surfaceSecondary,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                Icon(
                  isLimitReached ? Icons.lock_clock_rounded : Icons.card_giftcard_rounded,
                  size: 16,
                  color: isLimitReached ? AppColors.textTertiary : AppColors.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  '本日の広告視聴: $count / ${AppConstants.maxDailyAdRewards} 回',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
                const Spacer(),
                Text(
                  isLimitReached ? '上限に達しました（朝4時更新）' : 'あと $remaining 回可能',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: isLimitReached ? AppColors.textTertiary : AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: (!isLimitReached && !_isClaimingAd) ? _handleWatchAdAndClaim : null,
              icon: _isClaimingAd
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.play_circle_outline_rounded, size: 18),
              label: Text(
                _isClaimingAd
                    ? '受け取り処理中...'
                    : isLimitReached
                        ? '本日の受け取り上限に達しました'
                        : '広告を見て感想を受け取る',
              ),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 13),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
