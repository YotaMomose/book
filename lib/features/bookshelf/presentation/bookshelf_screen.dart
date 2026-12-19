import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/presentation/widgets/book_cover_image.dart';
import '../../../shared/presentation/widgets/loading_indicator.dart';
import '../application/bookshelf_notifier.dart';
import '../domain/user_book.dart';

class BookshelfScreen extends ConsumerStatefulWidget {
  const BookshelfScreen({super.key});

  @override
  ConsumerState<BookshelfScreen> createState() => _BookshelfScreenState();
}

class _BookshelfScreenState extends ConsumerState<BookshelfScreen> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: ref.read(bookshelfSearchQueryProvider),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _searchController.clear();
    ref.read(bookshelfSearchQueryProvider.notifier).clear();
  }

  @override
  Widget build(BuildContext context) {
    final bookshelfState = ref.watch(bookshelfNotifierProvider);
    final selectedFilter = ref.watch(bookshelfFilterProvider);
    final searchQuery = ref.watch(bookshelfSearchQueryProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('私の本棚'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded),
            tooltip: '本を追加',
            onPressed: () => context.push('/bookshelf/add'),
          ),
        ],
      ),
      body: Column(
        children: [
          // 本棚内検索バー
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
            child: TextField(
              controller: _searchController,
              onChanged: (value) {
                ref.read(bookshelfSearchQueryProvider.notifier).setQuery(value);
              },
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: '本棚内を検索（書名・著者・感想・ISBN）',
                hintStyle: const TextStyle(fontSize: 13, color: AppColors.textTertiary),
                prefixIcon: const Icon(Icons.search_rounded, size: 20, color: AppColors.textSecondary),
                suffixIcon: searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded, size: 18, color: AppColors.textSecondary),
                        tooltip: '検索をクリア',
                        onPressed: _clearSearch,
                      )
                    : null,
                isDense: true,
                filled: true,
                fillColor: AppColors.surface,
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: AppColors.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: AppColors.primary, width: 1.4),
                ),
              ),
            ),
          ),

          // ステータスタブ切り替え
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            color: AppColors.background,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildFilterChip(ref, null, 'すべて', selectedFilter == null),
                  const SizedBox(width: 8),
                  _buildFilterChip(ref, ReadingStatus.reading, '読んでいる', selectedFilter == ReadingStatus.reading),
                  const SizedBox(width: 8),
                  _buildFilterChip(ref, ReadingStatus.finished, '読了', selectedFilter == ReadingStatus.finished),
                  const SizedBox(width: 8),
                  _buildFilterChip(ref, ReadingStatus.wantToRead, '読みたい', selectedFilter == ReadingStatus.wantToRead),
                ],
              ),
            ),
          ),
          const Divider(height: 1),

          // 本棚グリッド
          Expanded(
            child: bookshelfState.when(
              data: (books) {
                if (books.isEmpty) {
                  return _buildEmptyView(context);
                }

                final filteredBooks = filterUserBooks(books, searchQuery);
                if (filteredBooks.isEmpty) {
                  return _buildNoSearchResultView(searchQuery);
                }

                return RefreshIndicator(
                  onRefresh: () => ref.read(bookshelfNotifierProvider.notifier).fetchBooks(),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (searchQuery.trim().isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                          child: Text(
                            '検索結果: ${filteredBooks.length} 件',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      Expanded(
                        child: GridView.builder(
                          padding: const EdgeInsets.all(16),
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            childAspectRatio: 0.58,
                            crossAxisSpacing: 14,
                            mainAxisSpacing: 16,
                          ),
                          itemCount: filteredBooks.length,
                          itemBuilder: (context, index) {
                            final book = filteredBooks[index];
                            return _buildBookGridItem(context, book);
                          },
                        ),
                      ),
                    ],
                  ),
                );
              },
              loading: () => const LoadingIndicator(message: '本棚を読み込んでいます...'),
              error: (e, _) => Center(
                child: Text('エラー: $e', style: const TextStyle(color: AppColors.error)),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/bookshelf/add'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.bookmark_add_rounded),
        label: const Text('本を追加'),
      ),
    );
  }

  Widget _buildFilterChip(WidgetRef ref, ReadingStatus? status, String label, bool isSelected) {
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (_) {
        ref.read(bookshelfFilterProvider.notifier).setFilter(status);
      },
      selectedColor: AppColors.primary,
      backgroundColor: AppColors.surface,
      labelStyle: TextStyle(
        fontSize: 13,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
        color: isSelected ? Colors.white : AppColors.textSecondary,
      ),
      side: BorderSide(
        color: isSelected ? AppColors.primary : AppColors.border,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    );
  }

  Widget _buildBookGridItem(BuildContext context, UserBook book) {
    Color badgeColor;
    switch (book.status) {
      case ReadingStatus.reading:
        badgeColor = AppColors.statusReading;
        break;
      case ReadingStatus.finished:
        badgeColor = AppColors.statusFinished;
        break;
      case ReadingStatus.wantToRead:
        badgeColor = AppColors.statusWantToRead;
        break;
    }

    return InkWell(
      onTap: () => context.push('/bookshelf/book/${book.bookId}'),
      borderRadius: BorderRadius.circular(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // 表紙とステータスバッジ
          Stack(
            children: [
              AspectRatio(
                aspectRatio: 0.72,
                child: BookCoverImage(
                  imageUrl: book.bookThumbnailUrl,
                  title: book.bookTitle,
                  width: double.infinity,
                  height: double.infinity,
                ),
              ),
              Positioned(
                top: 4,
                left: 4,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: badgeColor,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    book.status.label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              // 追加元ラベル（自分で追加 / 届いた感想から）
              Positioned(
                bottom: 4,
                right: 4,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                  decoration: BoxDecoration(
                    color: book.source == BookSource.delivery
                        ? const Color(0xFF6B4E71).withValues(alpha: 0.92) // 届いた手紙風の上品なプラム色
                        : Colors.black.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        book.source == BookSource.delivery ? Icons.mail_outline_rounded : Icons.person_outline_rounded,
                        size: 9,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        book.source == BookSource.delivery ? '感想から' : '自分で追加',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          // タイトル
          Text(
            book.bookTitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 2),
          // 著者名
          Text(
            book.bookAuthor,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 10,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoSearchResultView(String query) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.search_off_rounded, size: 52, color: AppColors.textTertiary),
            const SizedBox(height: 14),
            Text(
              '「$query」に一致する本がありません',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              '別のキーワードやステータスでお試しください。',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              onPressed: _clearSearch,
              icon: const Icon(Icons.clear_rounded, size: 18),
              label: const Text('検索条件をクリア'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyView(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.menu_book_rounded, size: 56, color: AppColors.textTertiary),
            const SizedBox(height: 16),
            const Text(
              'まだ本が登録されていません',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'バーコード読み取りや書籍名検索から、\n読んだ本や読みたい本を本棚に追加してみましょう。',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary, height: 1.5),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => context.push('/bookshelf/add'),
              icon: const Icon(Icons.add_rounded),
              label: const Text('最初の本を登録する'),
            ),
          ],
        ),
      ),
    );
  }
}
