import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import '../../../core/theme/app_colors.dart';

/// 書籍の表紙画像表示ウィジェット
/// 実際の表紙画像の高画質表示・キャッシュ、および取得失敗時の美しい装丁風プレースホルダー表示を提供
class BookCoverImage extends StatelessWidget {
  final String? imageUrl;
  final String title;
  final double width;
  final double height;
  final double borderRadius;

  const BookCoverImage({
    super.key,
    required this.imageUrl,
    required this.title,
    this.width = 80,
    this.height = 110,
    this.borderRadius = 6.0,
  });

  @override
  Widget build(BuildContext context) {
    final cleanUrl = _cleanImageUrl(imageUrl);

    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.surfaceSecondary,
        borderRadius: BorderRadius.circular(borderRadius),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 5,
            offset: const Offset(1, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: cleanUrl != null
            ? CachedNetworkImage(
                imageUrl: cleanUrl,
                fit: BoxFit.cover,
                width: width,
                height: height,
                placeholder: (context, url) => Shimmer.fromColors(
                  baseColor: AppColors.surfaceSecondary,
                  highlightColor: Colors.white,
                  child: Container(
                    width: width,
                    height: height,
                    color: AppColors.surfaceSecondary,
                  ),
                ),
                errorWidget: (context, url, error) => _buildPlaceholder(),
              )
            : _buildPlaceholder(),
      ),
    );
  }

  /// URLの正規化（https化、Google Booksのcurl除去）
  String? _cleanImageUrl(String? raw) {
    if (raw == null || raw.trim().isEmpty) return null;
    var cleaned = raw.trim();
    if (cleaned.startsWith('http://')) {
      cleaned = cleaned.replaceFirst('http://', 'https://');
    }
    cleaned = cleaned.replaceAll('&edge=curl', '');
    return cleaned;
  }

  /// 本の装丁風プレースホルダー（画像がない場合・ロード失敗時の上品なフォールバック）
  Widget _buildPlaceholder() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.primaryLight.withValues(alpha: 0.9),
            AppColors.primaryDark,
          ],
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.menu_book_rounded,
            color: AppColors.accentLight,
            size: 20,
          ),
          const SizedBox(height: 6),
          Text(
            title,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.w600,
              height: 1.25,
            ),
          ),
        ],
      ),
    );
  }
}
