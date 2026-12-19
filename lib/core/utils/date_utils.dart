import 'package:intl/intl.dart';
import '../constants/app_constants.dart';

/// 日付関連ユーティリティ
/// 日本時間（JST = UTC+9）午前4時を基準とする「アプリ内日付」の計算を行う
class AppDateUtils {
  const AppDateUtils._();

  /// 現在のJST時刻を取得
  static DateTime nowJst() {
    return DateTime.now().toUtc().add(const Duration(hours: 9));
  }

  /// 指定時刻（または現在）のアプリ基準日文字列（"YYYY-MM-DD"）を取得
  /// 午前4時より前は「前日の日付」として扱う
  static String getEffectiveDateString([DateTime? target]) {
    final jst = (target ?? DateTime.now()).toUtc().add(const Duration(hours: 9));
    final effective = jst.hour < AppConstants.resetHourJst
        ? jst.subtract(const Duration(days: 1))
        : jst;
    return DateFormat('yyyy-MM-dd').format(effective);
  }

  /// 2つの日時が「同じアプリ基準日」に属しているか判定
  static bool isSameEffectiveDate(DateTime a, DateTime b) {
    return getEffectiveDateString(a) == getEffectiveDateString(b);
  }

  /// 日時を表示用文字列（"2026/11/15"）にフォーマット
  static String formatDate(DateTime dateTime) {
    return DateFormat('yyyy/MM/dd').format(dateTime.toUtc().add(const Duration(hours: 9)));
  }

  /// 相対時間または日付を表示（"たった今", "3時間前", "昨日", "2026/11/15"）
  static String formatRelativeTime(DateTime dateTime) {
    final now = DateTime.now();
    final diff = now.difference(dateTime);

    if (diff.inMinutes < 1) {
      return 'たった今';
    } else if (diff.inHours < 1) {
      return '${diff.inMinutes}分前';
    } else if (diff.inDays < 1) {
      return '${diff.inHours}時間前';
    } else if (diff.inDays == 1) {
      return '昨日';
    } else if (diff.inDays < 7) {
      return '${diff.inDays}日前';
    } else {
      return formatDate(dateTime);
    }
  }
}
