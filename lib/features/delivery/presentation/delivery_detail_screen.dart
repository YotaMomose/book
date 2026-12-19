import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_utils.dart';
import '../../../shared/presentation/widgets/book_cover_image.dart';
import '../../../shared/presentation/widgets/spoiler_review_view.dart';
import '../../bookshelf/application/bookshelf_notifier.dart';
import '../../bookshelf/domain/user_book.dart';
import '../data/delivery_repository.dart';
import '../domain/delivery.dart';

class DeliveryDetailScreen extends ConsumerStatefulWidget {
  final Delivery delivery;
  const DeliveryDetailScreen({super.key, required this.delivery});

  @override
  ConsumerState<DeliveryDetailScreen> createState() => _DeliveryDetailScreenState();
}

class _DeliveryDetailScreenState extends ConsumerState<DeliveryDetailScreen> {
  late bool _isFavorite;

  @override
  void initState() {
    super.initState();
    _isFavorite = widget.delivery.isFavorite;
  }

  void _toggleFavorite() {
    setState(() => _isFavorite = !_isFavorite);
    ref.read(deliveryRepositoryProvider).toggleFavorite(widget.delivery.id, _isFavorite);
  }

  void _addToWishlist() {
    ref.read(bookshelfNotifierProvider.notifier).addBook(
      widget.delivery.toBook(),
      status: ReadingStatus.wantToRead,
      source: BookSource.delivery,
    );
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('本棚の「読みたい本」に追加しました')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.delivery;

    return Scaffold(
      appBar: AppBar(
        title: Text(d.type.label),
        actions: [
          IconButton(
            icon: Icon(
              _isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
              color: _isFavorite ? AppColors.favorite : AppColors.textSecondary,
            ),
            onPressed: _toggleFavorite,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BookCoverImage(
                  imageUrl: d.bookThumbnailUrl,
                  title: d.bookTitle,
                  width: 85,
                  height: 120,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        d.bookTitle,
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        d.bookAuthor,
                        style: const TextStyle(fontSize: 14, color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '届いた日: ${AppDateUtils.formatDate(d.deliveredAt)}',
                        style: const TextStyle(fontSize: 11, color: AppColors.textTertiary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Divider(),
            const SizedBox(height: 16),

            const Text(
              '届いた感想',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 10),

            SpoilerReviewView(
              reviewText: d.reviewText,
              isSpoiler: d.isSpoiler,
              showContainer: true,
              textStyle: const TextStyle(
                fontSize: 15,
                height: 1.8,
                color: AppColors.textPrimary,
                letterSpacing: 0.2,
              ),
            ),

            const SizedBox(height: 32),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _addToWishlist,
                icon: const Icon(Icons.bookmark_add_outlined),
                label: const Text('この本を読みたい本棚に追加する'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
