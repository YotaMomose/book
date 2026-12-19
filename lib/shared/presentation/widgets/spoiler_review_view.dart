import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';

/// ネタバレ配慮付きの感想表示ウィジェット
///
/// [isSpoiler] が true の場合、ユーザーが明示的に「同意して感想を表示する」を
/// タップするまで本文をマスクして非表示にします。
class SpoilerReviewView extends StatefulWidget {
  final String reviewText;
  final bool isSpoiler;
  final TextStyle? textStyle;
  final int? maxLines;
  final TextOverflow? overflow;
  final bool showContainer;

  const SpoilerReviewView({
    super.key,
    required this.reviewText,
    this.isSpoiler = false,
    this.textStyle,
    this.maxLines,
    this.overflow,
    this.showContainer = false,
  });

  @override
  State<SpoilerReviewView> createState() => _SpoilerReviewViewState();
}

class _SpoilerReviewViewState extends State<SpoilerReviewView> {
  late bool _isRevealed;

  @override
  void initState() {
    super.initState();
    // ネタバレを含まない場合は最初から表示、ネタバレを含む場合は非表示
    _isRevealed = !widget.isSpoiler;
  }

  @override
  void didUpdateWidget(covariant SpoilerReviewView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.reviewText != widget.reviewText || oldWidget.isSpoiler != widget.isSpoiler) {
      _isRevealed = !widget.isSpoiler;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isSpoiler && !_isRevealed) {
      return _buildSpoilerWarningCard(context);
    }

    final defaultStyle = const TextStyle(
      fontSize: 14,
      height: 1.8,
      color: AppColors.textPrimary,
    );

    final textWidget = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.isSpoiler) ...[
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: Colors.amber.shade100,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: Colors.amber.shade400, width: 0.8),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.warning_amber_rounded, size: 14, color: Colors.amber.shade900),
                    const SizedBox(width: 4),
                    Text(
                      'ネタバレを含む感想',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: Colors.amber.shade900,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: () => setState(() => _isRevealed = false),
                icon: const Icon(Icons.visibility_off_outlined, size: 14),
                label: const Text('隠す', style: TextStyle(fontSize: 12)),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  foregroundColor: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
        ],
        Text(
          widget.reviewText,
          maxLines: widget.maxLines,
          overflow: widget.overflow,
          style: widget.textStyle ?? defaultStyle,
        ),
      ],
    );

    if (widget.showContainer) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: textWidget,
      );
    }

    return textWidget;
  }

  Widget _buildSpoilerWarningCard(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF9ED), // 落ち着いた温かみのあるアンバー背景
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFFD599), width: 1.2),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.visibility_off_rounded, color: Colors.amber.shade800, size: 22),
              const SizedBox(width: 8),
              Text(
                'この感想にはネタバレが含まれています',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.amber.shade900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '物語の結末や核心部分に触れている可能性があります。\n同意して内容を閲覧しますか？',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              height: 1.5,
              color: Colors.amber.shade900.withValues(alpha: 0.85),
            ),
          ),
          const SizedBox(height: 14),
          ElevatedButton.icon(
            onPressed: () {
              setState(() => _isRevealed = true);
            },
            icon: const Icon(Icons.remove_red_eye_outlined, size: 16),
            label: const Text('同意して感想を表示する'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.amber.shade800,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
              textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
