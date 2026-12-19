import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../shared/presentation/widgets/book_cover_image.dart';
import '../../bookshelf/application/bookshelf_notifier.dart';
import '../../bookshelf/domain/user_book.dart';
import '../application/review_exchange_notifier.dart';

class ReviewSubmitScreen extends ConsumerStatefulWidget {
  final String bookId;
  const ReviewSubmitScreen({super.key, required this.bookId});

  @override
  ConsumerState<ReviewSubmitScreen> createState() => _ReviewSubmitScreenState();
}

class _ReviewSubmitScreenState extends ConsumerState<ReviewSubmitScreen> {
  final _textController = TextEditingController();
  int _charCount = 0;
  bool _isSubmitting = false;
  bool _isPublic = true; // 他の読者に見られるようにするか
  bool _isSpoiler = false;
  bool _isInitialized = false;
  String _initialReviewText = '';
  bool _initialIsPublic = true;
  bool _initialIsSpoiler = false;
  UserBook? _currentBook;

  @override
  void initState() {
    super.initState();
    _textController.addListener(() {
      setState(() {
        _charCount = _textController.text.trim().length;
      });
    });
  }

  void _initFromBook(UserBook book) {
    if (_isInitialized) return;
    _isInitialized = true;
    _currentBook = book;
    _initialReviewText = book.reviewText ?? '';
    _initialIsPublic = book.isPublic;
    _initialIsSpoiler = book.isSpoiler;
    if (book.reviewText != null && book.reviewText!.isNotEmpty) {
      _textController.text = book.reviewText!;
      _charCount = book.reviewText!.trim().length;
    }
    // 既存設定があれば引き継ぐ（未設定の場合は初期値true）
    _isPublic = book.isPublic;
    _isSpoiler = book.isSpoiler;
  }

  bool get _isDirty {
    return _isInitialized &&
        (_textController.text != _initialReviewText ||
            _isPublic != _initialIsPublic ||
            _isSpoiler != _initialIsSpoiler);
  }

  Future<void> _confirmBeforePop() async {
    final choice = await showDialog<String>(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) => AlertDialog(
        title: const Text('感想を保存しますか？'),
        content: const Text('変更した内容は保存されていません。保存してから戻りますか？'),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          SizedBox(
            width: double.infinity,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () =>
                            Navigator.of(dialogContext).pop('save'),
                        child: const Text('保存する'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextButton(
                        onPressed: () =>
                            Navigator.of(dialogContext).pop('discard'),
                        child: const Text('保存しない'),
                      ),
                    ),
                  ],
                ),
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop('cancel'),
                  child: const Text('キャンセル'),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    if (!mounted || choice == null || choice == 'cancel') return;

    if (choice == 'discard') {
      context.pop();
      return;
    }

    final book = _currentBook;
    if (choice == 'save' && book != null) {
      await _handleSave(book);
    }
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  bool get _isValid {
    if (_isPublic) {
      return _charCount >= AppConstants.minReviewLength &&
          _charCount <= AppConstants.maxReviewLength;
    } else {
      return _charCount >= 1 && _charCount <= AppConstants.maxReviewLength;
    }
  }

  Future<void> _handleSave(UserBook book) async {
    if (!_isValid || _isSubmitting) return;

    setState(() => _isSubmitting = true);
    final reviewText = _textController.text.trim();

    try {
      // 1. 本棚データ側の感想・公開設定を更新
      await ref
          .read(bookshelfNotifierProvider.notifier)
          .updateReview(
            bookId: book.bookId,
            text: reviewText,
            isPublic: _isPublic,
            isSpoiler: _isSpoiler,
          );

      if (!mounted) return;

      // 2. 他の読者に届ける場合（感想交換を実行）
      if (_isPublic) {
        final delivery = await ref
            .read(reviewExchangeNotifierProvider.notifier)
            .submitReviewAndExchange(
              bookId: book.bookId,
              text: reviewText,
              bookTitle: book.bookTitle,
              bookAuthor: book.bookAuthor,
              bookThumbnailUrl: book.bookThumbnailUrl,
              bookIsbn: book.bookIsbn,
              isSpoiler: _isSpoiler,
            );

        if (!mounted) return;
        // 結果画面へ遷移（受け取った感想を渡す）
        context.pushReplacement('/exchange/result', extra: delivery);
      } else {
        // 非公開の場合は本棚保存のみで前の画面へ戻る
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('感想を非公開で保存しました')));
        context.pop();
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('保存に失敗しました: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bookshelf = ref.watch(bookshelfNotifierProvider);

    return PopScope(
      canPop: !_isDirty,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop || !_isDirty || _isSubmitting) return;
        _confirmBeforePop();
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('感想を書く・編集')),
        body: bookshelf.when(
          data: (books) {
            final book = books
                .where((b) => b.bookId == widget.bookId)
                .firstOrNull;
            if (book == null) {
              return const Center(child: Text('対象の本が見つかりませんでした'));
            }

            _initFromBook(book);

            return SingleChildScrollView(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 書籍情報
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        BookCoverImage(
                          imageUrl: book.bookThumbnailUrl,
                          title: book.bookTitle,
                          width: 48,
                          height: 68,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                book.bookTitle,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                book.bookAuthor,
                                maxLines: 1,
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),

                  // 感想入力フォーム
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        '感想',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        _isPublic
                            ? '20〜${AppConstants.maxReviewLength}文字'
                            : '最大${AppConstants.maxReviewLength}文字',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  TextField(
                    controller: _textController,
                    maxLines: 9,
                    maxLength: AppConstants.maxReviewLength,
                    decoration: InputDecoration(
                      hintText: _isPublic
                          ? 'この本を読んで心が動いたこと、印象に残った言葉、新しい発見など、あなたの言葉で自由にお書きください...'
                          : '心に残った一節や自分だけの読書メモを自由に記録できます...',
                      counterText: _isPublic
                          ? '$_charCount / ${AppConstants.maxReviewLength} 文字 (最小 ${AppConstants.minReviewLength} 文字)'
                          : '$_charCount / ${AppConstants.maxReviewLength} 文字',
                      counterStyle: TextStyle(
                        color: _isValid
                            ? AppColors.textSecondary
                            : _charCount == 0
                            ? AppColors.textTertiary
                            : AppColors.error,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // 公開・非公開スイッチ（誰かに見られるようにするかどうか）
                  Container(
                    decoration: BoxDecoration(
                      color: _isPublic
                          ? AppColors.accentLight.withValues(alpha: 0.15)
                          : AppColors.surfaceSecondary,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: _isPublic ? AppColors.accent : AppColors.border,
                        width: 1.2,
                      ),
                    ),
                    child: SwitchListTile(
                      value: _isPublic,
                      onChanged: (val) {
                        setState(() {
                          _isPublic = val;
                        });
                      },
                      activeThumbColor: AppColors.primary,
                      title: Row(
                        children: [
                          Icon(
                            _isPublic
                                ? Icons.people_outline_rounded
                                : Icons.lock_outline_rounded,
                            size: 18,
                            color: _isPublic
                                ? AppColors.primary
                                : AppColors.textSecondary,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            _isPublic ? '他の読者に届ける（感想交換）' : '非公開（自分だけの記録）',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: _isPublic
                                  ? AppColors.primary
                                  : AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                      subtitle: Text(
                        _isPublic
                            ? '完全匿名で誰かに届き、別の読者の感想を1つ受け取れます。'
                            : '他の人には一切見られません。あなたの本棚だけに保存されます。',
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                          height: 1.4,
                        ),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 4,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // ネタバレ配慮は公開設定のときだけ表示
                  if (_isPublic) ...[
                    Container(
                      decoration: BoxDecoration(
                        color: _isSpoiler
                            ? const Color(0xFFFFF9ED)
                            : AppColors.surface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: _isSpoiler
                              ? const Color(0xFFFFD599)
                              : AppColors.border,
                          width: 1.2,
                        ),
                      ),
                      child: CheckboxListTile(
                        value: _isSpoiler,
                        onChanged: (val) {
                          setState(() {
                            _isSpoiler = val ?? false;
                          });
                        },
                        activeColor: Colors.amber.shade800,
                        title: Row(
                          children: [
                            Icon(
                              Icons.warning_amber_rounded,
                              size: 18,
                              color: _isSpoiler
                                  ? Colors.amber.shade900
                                  : AppColors.textSecondary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'ネタバレを含む',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: _isSpoiler
                                    ? Colors.amber.shade900
                                    : AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                        subtitle: const Text(
                          '物語の結末や核心部分に触れている場合はチェックしてください。他の読者には警告が表示され、同意後に感想が開示されます。',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                            height: 1.4,
                          ),
                        ),
                        controlAffinity: ListTileControlAffinity.leading,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],

                  // 補足説明メッセージ
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceSecondary,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          _isPublic
                              ? Icons.shield_outlined
                              : Icons.lock_outline,
                          size: 18,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _isPublic
                                ? '共有される感想は完全匿名です。アカウント名や個人情報は一切公開されません。'
                                : '非公開設定のため、外部には一切送信されません。いつでも後から共有設定に変更できます。',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                              height: 1.4,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),

                  // 保存・送信ボタン
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _isValid && !_isSubmitting
                          ? () => _handleSave(book)
                          : null,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        backgroundColor: _isPublic
                            ? AppColors.primary
                            : AppColors.textPrimary,
                      ),
                      child: _isSubmitting
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(_isPublic ? '感想を届けて交換する' : '非公開で保存する'),
                    ),
                  ),
                ],
              ),
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('エラー: $e')),
        ),
      ),
    );
  }
}
