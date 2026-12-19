import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_utils.dart';
import '../../../shared/presentation/widgets/book_cover_image.dart';
import '../../../shared/presentation/widgets/loading_indicator.dart';
import '../../delivery/data/delivery_repository.dart';
import '../../delivery/domain/delivery.dart';

final favoriteDeliveriesProvider = FutureProvider.autoDispose<List<Delivery>>((ref) async {
  final repo = ref.watch(deliveryRepositoryProvider);
  return repo.getDeliveryHistory(favoritesOnly: true);
});

class FavoritesScreen extends ConsumerWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favoritesAsync = ref.watch(favoriteDeliveriesProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('お気に入りの感想'),
      ),
      body: favoritesAsync.when(
        data: (favorites) {
          if (favorites.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(Icons.favorite_border_rounded, size: 52, color: AppColors.textTertiary),
                  SizedBox(height: 16),
                  Text('お気に入りに保存した感想はありません', style: TextStyle(color: AppColors.textSecondary)),
                  SizedBox(height: 6),
                  Text(
                    '届いた感想のハートマークを押すと、\nここに大切に保管されます（保存上限なし）。',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: AppColors.textTertiary),
                  ),
                ],
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemCount: favorites.length,
            separatorBuilder: (context, index) => const Divider(height: 1),
            itemBuilder: (context, index) {
              final item = favorites[index];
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
                      '届いた日: ${AppDateUtils.formatDate(item.deliveredAt)}',
                      style: const TextStyle(fontSize: 10, color: AppColors.textTertiary),
                    ),
                  ],
                ),
                trailing: const Icon(Icons.favorite_rounded, color: AppColors.favorite, size: 18),
                onTap: () {
                  context.push('/home/delivery/${item.id}', extra: item);
                },
              );
            },
          );
        },
        loading: () => const LoadingIndicator(message: 'お気に入りを読み込み中...'),
        error: (e, _) => Center(child: Text('エラー: $e')),
      ),
    );
  }
}
