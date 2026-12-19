import 'package:flutter/material.dart';

/// アプリのカラーパレット
/// 「本との偶然の出会い」をテーマにした、紙・インク・珈琲を想起させる温かみのある色調
class AppColors {
  const AppColors._();

  // プライマリー（落ち着いた深みのあるインディゴ/ブックネイビー）
  static const Color primary = Color(0xFF2C3E50);
  static const Color primaryLight = Color(0xFF34495E);
  static const Color primaryDark = Color(0xFF1A252F);

  // アクセント（アンバー/温かみのある読書灯の光）
  static const Color accent = Color(0xFFD4A373);
  static const Color accentLight = Color(0xFFE9D8A6);

  // 背景色（紙の優しさを感じるアイボリー/オフホワイト）
  static const Color background = Color(0xFFFAF8F5);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceSecondary = Color(0xFFF0EDE6);

  // テキスト色（濃い墨色/柔らかいチャコール）
  static const Color textPrimary = Color(0xFF2B2B2B);
  static const Color textSecondary = Color(0xFF6B6560);
  static const Color textTertiary = Color(0xFF9E9892);

  // ボーダー・ディバイダー
  static const Color border = Color(0xFFE4DFD7);
  static const Color divider = Color(0xFFEFECE6);

  // 状態カラー
  static const Color statusWantToRead = Color(0xFFE76F51); // 読みたい（朱）
  static const Color statusReading = Color(0xFF2A9D8F);    // 読んでいる（青緑）
  static const Color statusFinished = Color(0xFF457B9D);   // 読了（藍）

  // お気に入り
  static const Color favorite = Color(0xFFE63946);

  // エラー・警告
  static const Color error = Color(0xFFD90429);
  static const Color success = Color(0xFF38B000);
}
