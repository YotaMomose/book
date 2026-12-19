import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_utils.dart';
import '../../../shared/presentation/widgets/book_cover_image.dart';
import '../../../shared/presentation/widgets/loading_indicator.dart';
import '../data/delivery_repository.dart';
import '../domain/delivery.dart';

final deliveryHistoryProvider = FutureProvider.autoDispose<List<Delivery>>((ref) async {
  final repo = ref.watch(deliveryRepositoryProvider);
  return repo.getDeliveryHistory();
});

class DeliveryHistoryScreen extends ConsumerWidget {
  const DeliveryHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyAsync = ref.watch(deliveryHistoryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('届いた感想の手紙箱'),
      ),
      body: historyAsync.when(
        data: (deliveries) {
          if (deliveries.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(Icons.mail_outline_rounded, size: 50, color: AppColors.textTertiary),
                  SizedBox(height: 14),
                  Text('まだ届いた感想がありません', style: TextStyle(color: AppColors.textSecondary)),
                ],
              ),
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Text(
                  '保存件数: ${deliveries.length} / ${AppConstants.maxStoredDeliveries} 件 (古い順に更新)',
                  style: const TextStyle(fontSize: 12, color: AppColors.textTertiary),
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: ListView.separated(
                  itemCount: deliveries.length,
                  separatorBuilder: (context, index) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final item = deliveries[index];
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      leading: BookCoverImage(
                        imageUrl: item.bookThumbnailUrl,
                        title: item.bookTitle,
                        width: 44,
                        height: 62,
                      ),
                      title: Text(
                        item.bookTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 2),
                          Text(
                            '"${item.reviewText}"',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.4),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${item.type.label} • ${AppDateUtils.formatRelativeTime(item.deliveredAt)}',
                            style: const TextStyle(fontSize: 10, color: AppColors.textTertiary),
                          ),
                        ],
                      ),
                      trailing: Icon(
                        item.isFavorite ? Icons.favorite_rounded : Icons.chevron_right_rounded,
                        color: item.isFavorite ? AppColors.favorite : AppColors.textTertiary,
                        size: item.isFavorite ? 18 : 22,
                      ),
                      onTap: () {
                        context.push('/home/delivery/${item.id}', extra: item);
                      },
                    );
                  },
                ),
              ),
            ],
          );
        },
        loading: () => const LoadingIndicator(message: '手紙箱を開いています...'),
        error: (e, _) => Center(child: Text('エラー: $e')),
      ),
    );
  }
}
