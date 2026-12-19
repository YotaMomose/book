import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_utils.dart';
import '../../../shared/presentation/widgets/book_cover_image.dart';
import '../application/bookshelf_notifier.dart';
import '../domain/user_book.dart';

class BookDetailScreen extends ConsumerStatefulWidget {
  final String bookId;
  const BookDetailScreen({super.key, required this.bookId});

  @override
  ConsumerState<BookDetailScreen> createState() => _BookDetailScreenState();
}

class _BookDetailScreenState extends ConsumerState<BookDetailScreen> {
  @override
  Widget build(BuildContext context) {
    final bookshelf = ref.watch(bookshelfNotifierProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('本の詳細'),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.delete_outline_rounded,
              color: AppColors.error,
            ),
            tooltip: '本棚から削除',
            onPressed: () => _showDeleteConfirmDialog(),
          ),
        ],
      ),
      body: bookshelf.when(
        data: (books) {
          final book = books
              .where((b) => b.bookId == widget.bookId)
              .firstOrNull;
          if (book == null) {
            return const Center(child: Text('本が見つかりませんでした'));
          }

          final hasReview =
              book.reviewText != null && book.reviewText!.trim().isNotEmpty;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 書籍ヘッダー
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    BookCoverImage(
                      imageUrl: book.bookThumbnailUrl,
                      title: book.bookTitle,
                      width: 95,
                      height: 135,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            book.bookTitle,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            book.bookAuthor,
                            style: const TextStyle(
                              fontSize: 14,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          if (book.bookIsbn != null) ...[
                            const SizedBox(height: 6),
                            Text(
                              'ISBN: ${book.bookIsbn}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textTertiary,
                              ),
                            ),
                          ],
                          const SizedBox(height: 14),

                          // 読書ステータス変更プルダウン & 追加元バッジ
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceSecondary,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: DropdownButtonHideUnderline(
                                  child: DropdownButton<ReadingStatus>(
                                    value: book.status,
                                    isDense: true,
                                    icon: const Icon(
                                      Icons.arrow_drop_down,
                                      color: AppColors.textSecondary,
                                    ),
                                    items: ReadingStatus.values.map((s) {
                                      return DropdownMenuItem(
                                        value: s,
                                        child: Text(
                                          s.label,
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.bold,
                                            color: s == ReadingStatus.finished
                                                ? AppColors.statusFinished
                                                : s == ReadingStatus.reading
                                                ? AppColors.statusReading
                                                : AppColors.statusWantToRead,
                                          ),
                                        ),
                                      );
                                    }).toList(),
                                    onChanged: (newStatus) {
                                      if (newStatus != null) {
                                        ref
                                            .read(
                                              bookshelfNotifierProvider
                                                  .notifier,
                                            )
                                            .updateStatus(
                                              book.bookId,
                                              newStatus,
                                            );
                                      }
                                    },
                                  ),
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: book.source == BookSource.delivery
                                      ? const Color(0xFFF3E8F4)
                                      : AppColors.surfaceSecondary,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: book.source == BookSource.delivery
                                        ? const Color(0xFFC7A8CE)
                                        : AppColors.border,
                                    width: 0.8,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      book.source == BookSource.delivery
                                          ? Icons.mail_outline_rounded
                                          : Icons.person_outline_rounded,
                                      size: 13,
                                      color: book.source == BookSource.delivery
                                          ? const Color(0xFF6B4E71)
                                          : AppColors.textSecondary,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      book.source.label,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color:
                                            book.source == BookSource.delivery
                                            ? const Color(0xFF6B4E71)
                                            : AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                const Divider(),
                const SizedBox(height: 16),

                // 読書日情報
                Row(
                  children: [
                    if (book.startDate != null) ...[
                      const Icon(
                        Icons.play_circle_outline_rounded,
                        size: 16,
                        color: AppColors.textSecondary,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '開始: ${AppDateUtils.formatDate(book.startDate!)}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                    if (book.finishDate != null) ...[
                      const SizedBox(width: 16),
                      const Icon(
                        Icons.check_circle_outline_rounded,
                        size: 16,
                        color: AppColors.statusFinished,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '読了: ${AppDateUtils.formatDate(book.finishDate!)}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 20),

                // 感想セクション（1冊につき1つ、誰かに届けるか非公開かを管理）
                Row(
                  children: [
                    const Text(
                      '感想',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (hasReview) ...[
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: book.isPublic
                              ? AppColors.accentLight.withValues(alpha: 0.2)
                              : AppColors.surfaceSecondary,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: book.isPublic
                                ? AppColors.accent
                                : AppColors.border,
                            width: 0.8,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              book.isPublic
                                  ? Icons.people_outline_rounded
                                  : Icons.lock_outline_rounded,
                              size: 12,
                              color: book.isPublic
                                  ? AppColors.primary
                                  : AppColors.textSecondary,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              book.isPublic ? '匿名で共有中' : '非公開',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: book.isPublic
                                    ? AppColors.primary
                                    : AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (book.isSpoiler) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.amber.shade100,
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: Colors.amber.shade400,
                              width: 0.8,
                            ),
                          ),
                          child: Text(
                            'ネタバレあり',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Colors.amber.shade900,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ],
                ),
                const SizedBox(height: 8),

                // 感想表示カード
                if (hasReview)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Text(
                      book.reviewText!,
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.textPrimary,
                        height: 1.6,
                      ),
                    ),
                  )
                else
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      vertical: 24,
                      horizontal: 16,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceSecondary.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppColors.border,
                        style: BorderStyle.none,
                      ),
                    ),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.rate_review_outlined,
                          size: 32,
                          color: AppColors.textTertiary,
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'まだ感想はありません',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          '感想を書いて、非公開メモまたは匿名交換を選べます',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.textTertiary,
                          ),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: () {
                            context.push('/exchange/submit/${book.bookId}');
                          },
                          icon: const Icon(Icons.add_rounded, size: 16),
                          label: const Text('感想を書く'),
                        ),
                      ],
                    ),
                  ),

                const SizedBox(height: 32),

                // 下部アクションボタン
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      context.push('/exchange/submit/${book.bookId}');
                    },
                    icon: Icon(
                      hasReview
                          ? Icons.settings_outlined
                          : Icons.mark_email_read_outlined,
                    ),
                    label: Text(hasReview ? '感想を編集・公開設定を変更する' : '感想を書いて届ける'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      backgroundColor: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('エラー: $e')),
      ),
    );
  }

  void _showDeleteConfirmDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('本棚から削除'),
        content: const Text('この本を本棚から削除しますか？\n（読書記録や感想も削除されます）'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('キャンセル'),
          ),
          TextButton(
            onPressed: () {
              ref
                  .read(bookshelfNotifierProvider.notifier)
                  .removeBook(widget.bookId);
              Navigator.pop(ctx);
              context.pop();
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(const SnackBar(content: Text('本棚から削除しました')));
            },
            child: const Text('削除する', style: TextStyle(color: AppColors.error)),
          ),
        ],
      ),
    );
  }
}
