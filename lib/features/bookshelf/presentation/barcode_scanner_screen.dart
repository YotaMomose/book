import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/domain/book.dart';
import '../../../shared/presentation/widgets/book_cover_image.dart';
import '../../../shared/presentation/widgets/loading_indicator.dart';
import '../application/bookshelf_notifier.dart';
import '../data/book_api_service.dart';
import '../domain/user_book.dart';

class BarcodeScannerScreen extends ConsumerStatefulWidget {
  const BarcodeScannerScreen({super.key});

  @override
  ConsumerState<BarcodeScannerScreen> createState() => _BarcodeScannerScreenState();
}

class _BarcodeScannerScreenState extends ConsumerState<BarcodeScannerScreen> {
  final MobileScannerController _controller = MobileScannerController(
    formats: const [BarcodeFormat.ean13],
    detectionSpeed: DetectionSpeed.normal,
  );

  final _apiService = BookApiService();
  bool _isProcessing = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) async {
    if (_isProcessing) return;

    for (final barcode in capture.barcodes) {
      final rawValue = barcode.rawValue;
      if (rawValue != null && BookApiService.isValidJapaneseBookIsbn(rawValue)) {
        setState(() => _isProcessing = true);
        await _processIsbn(rawValue);
        break;
      }
    }
  }

  Future<void> _processIsbn(String isbn) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const Center(
        child: Card(
          child: Padding(
            padding: EdgeInsets.all(24.0),
            child: LoadingIndicator(message: '書籍情報を取得中...'),
          ),
        ),
      ),
    );

    try {
      final book = await _apiService.fetchBookByIsbn(isbn);
      if (!mounted) return;
      Navigator.pop(context);

      if (book != null) {
        _showBookResultDialog(book);
      } else {
        _showNotFoundDialog(isbn);
      }
    } catch (_) {
      if (!mounted) return;
      Navigator.pop(context);
      _showNotFoundDialog(isbn);
    }
  }

  void _showBookResultDialog(Book book) {
    var selectedStatus = ReadingStatus.wantToRead;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text('本が見つかりました'),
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
                      width: 60,
                      height: 85,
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
                const Text('読書ステータス:', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                DropdownButtonFormField<ReadingStatus>(
                  initialValue: selectedStatus,
                  decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8)),
                  items: ReadingStatus.values.map((s) {
                    return DropdownMenuItem(value: s, child: Text(s.label));
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) setDialogState(() => selectedStatus = val);
                  },
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  setState(() => _isProcessing = false);
                },
                child: const Text('スキャンに戻る'),
              ),
              ElevatedButton(
                onPressed: () {
                  ref.read(bookshelfNotifierProvider.notifier).addBook(
                    book,
                    status: selectedStatus,
                  );
                  Navigator.pop(ctx);
                  context.pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('「${book.title}」を本棚に追加しました')),
                  );
                },
                child: const Text('本棚に追加'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showNotFoundDialog(String isbn) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('書籍が見つかりませんでした'),
        content: Text('ISBN: $isbn に該当する書籍データを取得できませんでした。手動で登録しますか？'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              setState(() => _isProcessing = false);
            },
            child: const Text('もう一度スキャン'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              context.pop();
            },
            child: const Text('手動で登録する'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ISBNバーコード読取'),
        actions: [
          IconButton(
            icon: const Icon(Icons.flash_on_rounded),
            onPressed: () => _controller.toggleTorch(),
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
          ),
          Center(
            child: Container(
              width: 260,
              height: 160,
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.accent, width: 2.5),
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          Positioned(
            bottom: 60,
            left: 20,
            right: 20,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text(
                '裏表紙のISBNバーコード（978または979から始まる上のバーコード）を枠に合わせてください',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white, fontSize: 13, height: 1.4),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
