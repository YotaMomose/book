import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/presentation/widgets/book_cover_image.dart';
import '../../../shared/presentation/widgets/spoiler_review_view.dart';
import '../../bookshelf/application/bookshelf_notifier.dart';
import '../../bookshelf/domain/user_book.dart';
import '../../delivery/data/delivery_repository.dart';
import '../../delivery/domain/delivery.dart';

class ExchangeResultScreen extends ConsumerStatefulWidget {
  final Delivery? delivery;
  final bool isAdReward;
  const ExchangeResultScreen({
    super.key,
    this.delivery,
    this.isAdReward = false,
  });

  @override
  ConsumerState<ExchangeResultScreen> createState() => _ExchangeResultScreenState();
}

class _ExchangeResultScreenState extends ConsumerState<ExchangeResultScreen> {
  late bool _isFavorite;

  @override
  void initState() {
    super.initState();
    _isFavorite = widget.delivery?.isFavorite ?? false;
  }

  void _toggleFavorite() {
    if (widget.delivery == null) return;
    setState(() => _isFavorite = !_isFavorite);
    ref.read(deliveryRepositoryProvider).toggleFavorite(widget.delivery!.id, _isFavorite);
  }

  void _addToWishlist() {
    if (widget.delivery == null) return;
    ref.read(bookshelfNotifierProvider.notifier).addBook(
      widget.delivery!.toBook(),
      status: ReadingStatus.wantToRead,
      source: BookSource.delivery,
    );
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('本棚の「読みたい本」に追加しました')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final delivery = widget.delivery;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('新しい感想との出会い'),
        actions: [
          IconButton(
            icon: const Icon(Icons.close_rounded),
            onPressed: () => context.go('/exchange'),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.accentLight.withValues(alpha: 0.4),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.mark_email_read_rounded, size: 40, color: AppColors.primary),
            ),
            const SizedBox(height: 16),
            const Text(
              '感想が届きました！',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 6),
            Text(
              widget.isAdReward
                  ? '広告のごほうびとして、誰かの読書体験をお届けします'
                  : '誰かが紡いだ読書体験をお届けします',
              style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 24),

            if (delivery == null) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.inventory_2_outlined, size: 40, color: AppColors.textTertiary),
                    const SizedBox(height: 12),
                    Text(
                      widget.isAdReward ? '現在届けられる感想がありません' : '投稿ありがとうございます！',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      widget.isAdReward
                          ? '現在届けられる新しい感想がありませんでした。\n時間をおいてから再度お試しください。'
                          : '現在届けられる他のユーザーの感想がありませんでした。\nあなたの感想は次の誰かに届きます！',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.5),
                    ),
                  ],
                ),
              ),
            ] else ...[
              Card(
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
                            width: 70,
                            height: 100,
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  delivery.bookTitle,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  delivery.bookAuthor,
                                  maxLines: 1,
                                  style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      const Divider(),
                      const SizedBox(height: 14),
                      SpoilerReviewView(
                        reviewText: '"${delivery.reviewText}"',
                        isSpoiler: delivery.isSpoiler,
                        textStyle: const TextStyle(
                          fontSize: 14,
                          height: 1.8,
                          fontStyle: FontStyle.italic,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          IconButton(
                            icon: Icon(
                              _isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                              color: _isFavorite ? AppColors.favorite : AppColors.textSecondary,
                            ),
                            onPressed: _toggleFavorite,
                          ),
                          const Spacer(),
                          OutlinedButton.icon(
                            onPressed: _addToWishlist,
                            icon: const Icon(Icons.bookmark_add_outlined, size: 18),
                            label: const Text('読みたい本に追加'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],

            const SizedBox(height: 32),

            if (widget.isAdReward) ...[
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => context.go('/exchange'),
                  child: const Text('感想交換に戻る'),
                ),
              ),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => context.go('/home'),
                child: const Text('ホームに戻る'),
              ),
            ] else
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => context.go('/home'),
                  child: const Text('ホームに戻る'),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
