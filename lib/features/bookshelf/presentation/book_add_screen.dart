import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/domain/book.dart';
import '../../../shared/presentation/widgets/book_cover_image.dart';
import '../../../shared/presentation/widgets/loading_indicator.dart';
import '../application/bookshelf_notifier.dart';
import '../data/book_api_service.dart';
import '../domain/user_book.dart';

class BookAddScreen extends ConsumerStatefulWidget {
  const BookAddScreen({super.key});

  @override
  ConsumerState<BookAddScreen> createState() => _BookAddScreenState();
}

class _BookAddScreenState extends ConsumerState<BookAddScreen> {
  final _searchController = TextEditingController();
  final _apiService = BookApiService();

  List<Book> _searchResults = [];
  bool _isLoading = false;
  String? _statusMessage;
  bool _hasSearched = false;

  ReadingStatus _selectedStatus = ReadingStatus.wantToRead;

  Future<void> _performSearch() async {
    final query = _searchController.text.trim();
    if (query.isEmpty) return;

    // キーボードを閉じる
    FocusScope.of(context).unfocus();

    setState(() {
      _isLoading = true;
      _statusMessage = null;
      _hasSearched = true;
    });

    try {
      final results = await _apiService.searchBooksByKeyword(query);
      if (!mounted) return;

      setState(() {
        _searchResults = results;
        if (results.isEmpty) {
          _statusMessage = '「$query」に一致する書籍が見つかりませんでした。\n書籍名や著者名を変えて検索するか、下の「手動で入力」から登録できます。';
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _statusMessage = '通信エラーが発生しました。接続環境をご確認いただくか、手動で登録してください。';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _showAddConfirmDialog(Book book) {
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text('本棚に追加'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    BookCoverImage(
                      imageUrl: book.thumbnailUrl,
                      title: book.title,
                      width: 55,
                      height: 80,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            book.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            book.author,
                            maxLines: 1,
                            style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                          ),
                          if (book.publisher != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              book.publisher!,
                              maxLines: 1,
                              style: const TextStyle(color: AppColors.textTertiary, fontSize: 11),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const Text('ステータスを選択:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                DropdownButtonFormField<ReadingStatus>(
                  initialValue: _selectedStatus,
                  decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
                  items: ReadingStatus.values.map((s) {
                    return DropdownMenuItem(value: s, child: Text(s.label));
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setDialogState(() => _selectedStatus = val);
                    }
                  },
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('キャンセル'),
              ),
              ElevatedButton(
                onPressed: () {
                  ref.read(bookshelfNotifierProvider.notifier).addBook(
                    book,
                    status: _selectedStatus,
                  );
                  Navigator.pop(ctx);
                  context.pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('「${book.title}」を本棚に追加しました')),
                  );
                },
                child: const Text('追加する'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showManualInputDialog() {
    final titleController = TextEditingController();
    final authorController = TextEditingController();
    final isbnController = TextEditingController();
    final coverUrlController = TextEditingController();
    var manualStatus = ReadingStatus.wantToRead;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text('手動で本を登録'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: titleController,
                    decoration: const InputDecoration(
                      labelText: '書籍タイトル *',
                      hintText: '例：走れメロス',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: authorController,
                    decoration: const InputDecoration(
                      labelText: '著者名',
                      hintText: '例：太宰治',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: isbnController,
                    decoration: const InputDecoration(
                      labelText: 'ISBNコード（任意）',
                      hintText: '例：9784101001012（入力で表紙自動設定）',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: coverUrlController,
                    decoration: const InputDecoration(
                      labelText: '表紙画像URL（任意）',
                      hintText: 'https://...',
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<ReadingStatus>(
                    initialValue: manualStatus,
                    decoration: const InputDecoration(labelText: '読書ステータス'),
                    items: ReadingStatus.values.map((s) {
                      return DropdownMenuItem(value: s, child: Text(s.label));
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) setDialogState(() => manualStatus = val);
                    },
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('キャンセル')),
              ElevatedButton(
                onPressed: () {
                  final title = titleController.text.trim();
                  if (title.isEmpty) return;

                  final author = authorController.text.trim();
                  final isbn = isbnController.text.trim();
                  var coverUrl = coverUrlController.text.trim();

                  if (coverUrl.isEmpty && isbn.isNotEmpty) {
                    coverUrl = AppConstants.getDirectCoverUrlByIsbn(isbn);
                  }

                  final book = Book(
                    id: isbn.isNotEmpty ? isbn : 'manual_${DateTime.now().millisecondsSinceEpoch}',
                    title: title,
                    author: author.isEmpty ? '著者不明' : author,
                    isbn: isbn.isNotEmpty ? isbn : null,
                    thumbnailUrl: coverUrl.isNotEmpty ? coverUrl : null,
                  );

                  ref.read(bookshelfNotifierProvider.notifier).addBook(
                    book,
                    status: manualStatus,
                  );
                  Navigator.pop(ctx);
                  context.pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('「$title」を本棚に追加しました')),
                  );
                },
                child: const Text('登録する'),
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('本を追加'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => context.push('/bookshelf/add/scan'),
                    icon: const Icon(Icons.qr_code_scanner_rounded),
                    label: const Text('バーコード読取'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _showManualInputDialog,
                    icon: const Icon(Icons.edit_note_rounded),
                    label: const Text('手動で入力'),
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),

          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: '書籍名や著者名で検索（例：ノルウェイの森、夏目漱石）',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear_rounded),
                              onPressed: () {
                                _searchController.clear();
                                setState(() {
                                  _searchResults = [];
                                  _statusMessage = null;
                                  _hasSearched = false;
                                });
                              },
                            )
                          : null,
                    ),
                    textInputAction: TextInputAction.search,
                    onSubmitted: (_) => _performSearch(),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _isLoading ? null : _performSearch,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
                  ),
                  child: const Text('検索'),
                ),
              ],
            ),
          ),

          Expanded(
            child: _isLoading
                ? const LoadingIndicator(message: '国会図書館データベースから検索中...')
                : _statusMessage != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(28.0),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.search_off_rounded, size: 48, color: AppColors.textTertiary),
                              const SizedBox(height: 14),
                              Text(
                                _statusMessage!,
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: AppColors.textSecondary, height: 1.5, fontSize: 13),
                              ),
                              const SizedBox(height: 20),
                              OutlinedButton.icon(
                                onPressed: _showManualInputDialog,
                                icon: const Icon(Icons.edit_note_rounded),
                                label: const Text('手動でこの本を登録する'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : !_hasSearched
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: const [
                                Icon(Icons.search_rounded, size: 48, color: AppColors.textTertiary),
                                SizedBox(height: 12),
                                Text(
                                  '書籍名や著者名を入力して検索してください',
                                  style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                                ),
                                SizedBox(height: 4),
                                Text(
                                  '国会図書館の所蔵データベースから瞬時に検索されます',
                                  style: TextStyle(color: AppColors.textTertiary, fontSize: 11),
                                ),
                              ],
                            ),
                          )
                        : ListView.separated(
                            itemCount: _searchResults.length,
                            separatorBuilder: (context, index) => const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final book = _searchResults[index];
                              return ListTile(
                                leading: BookCoverImage(
                                  imageUrl: book.thumbnailUrl,
                                  title: book.title,
                                  width: 44,
                                  height: 62,
                                ),
                                title: Text(
                                  book.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                                ),
                                subtitle: Text(
                                  '${book.author}${book.publisher != null ? ' • ${book.publisher}' : ''}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                ),
                                trailing: const Icon(Icons.add_circle_outline_rounded, color: AppColors.primary),
                                onTap: () => _showAddConfirmDialog(book),
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }
}
