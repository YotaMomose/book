import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_utils.dart';
import '../../../shared/presentation/widgets/book_cover_image.dart';
import '../../../shared/presentation/widgets/loading_indicator.dart';
import '../../../shared/presentation/widgets/spoiler_review_view.dart';
import '../../delivery/application/daily_delivery_notifier.dart';
import '../domain/delivery.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dailyState = ref.watch(dailyDeliveryNotifierProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text(AppConstants.appName),
        actions: [
          IconButton(
            icon: const Icon(Icons.history_rounded),
            tooltip: '過去に届いた感想',
            onPressed: () => context.push('/home/history'),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.read(dailyDeliveryNotifierProvider.notifier).refresh(),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.accentLight.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.auto_awesome, size: 16, color: AppColors.primary),
                    const SizedBox(width: 6),
                    Text(
                      '今日の一冊との出会い (${AppDateUtils.getEffectiveDateString()})',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              dailyState.when(
                data: (delivery) {
                  if (delivery == null) {
                    return _buildEmptyCard(context, ref);
                  }
                  return _buildDeliveryCard(context, ref, delivery);
                },
                loading: () => const SizedBox(
                  height: 320,
                  child: LoadingIndicator(message: '今日の感想を探しています...'),
                ),
                error: (e, _) => SizedBox(
                  height: 240,
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text('エラーが発生しました: $e', style: const TextStyle(color: AppColors.error)),
                        const SizedBox(height: 12),
                        OutlinedButton(
                          onPressed: () => ref.read(dailyDeliveryNotifierProvider.notifier).refresh(),
                          child: const Text('再試行'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 28),

              InkWell(
                onTap: () => context.push('/home/history'),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: const BoxDecoration(
                          color: AppColors.surfaceSecondary,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.markunread_mailbox_outlined, color: AppColors.primary),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: const [
                            Text(
                              '届いた感想の手紙箱',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: AppColors.textPrimary,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              '過去に出会った本と感想を見返す',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded, color: AppColors.textTertiary),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDeliveryCard(BuildContext context, WidgetRef ref, Delivery delivery) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(18.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BookCoverImage(
                  imageUrl: delivery.bookThumbnailUrl,
                  title: delivery.bookTitle,
                  width: 75,
                  height: 105,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        delivery.bookTitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        delivery.bookAuthor,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 12),

            SpoilerReviewView(
              reviewText: '"${delivery.reviewText}"',
              isSpoiler: delivery.isSpoiler,
              maxLines: 5,
              overflow: TextOverflow.ellipsis,
              textStyle: const TextStyle(
                fontSize: 14,
                height: 1.7,
                fontStyle: FontStyle.italic,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 16),

            Row(
              children: [
                IconButton(
                  icon: Icon(
                    delivery.isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                    color: delivery.isFavorite ? AppColors.favorite : AppColors.textSecondary,
                  ),
                  onPressed: () {
                    ref.read(dailyDeliveryNotifierProvider.notifier).toggleFavorite(delivery.id);
                  },
                ),
                const Spacer(),
                OutlinedButton.icon(
                  onPressed: () {
                    ref.read(dailyDeliveryNotifierProvider.notifier).addBookToWishlist(delivery.toBook());
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('本棚の「読みたい本」に追加しました')),
                    );
                  },
                  icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                  label: const Text('読みたい本に追加'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyCard(BuildContext context, WidgetRef ref) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 36),
        child: Center(
          child: Column(
            children: const [
              Icon(Icons.mail_outline_rounded, size: 48, color: AppColors.textTertiary),
              SizedBox(height: 16),
              Text(
                '現在届けられる感想がありません',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              SizedBox(height: 8),
              Text(
                '感想を投稿すると、感想交換で新しい本に出会えます。\nまた明日（朝4時更新）をお楽しみに！',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
