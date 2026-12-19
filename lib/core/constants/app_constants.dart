/// アプリ共通の定数定義
class AppConstants {
  const AppConstants._();

  // アプリ情報
  static const String appName = 'ブックセレンディピティ';
  static const String appTagline = '本との偶然の出会い';

  // 感想の文字数制限（確定仕様）
  static const int minReviewLength = 20;
  static const int maxReviewLength = 2000;

  // 感想交換・配信の制限（確定仕様）
  static const int maxDailyExchanges = 5; // 1日の感想交換受け取り上限
  static const int maxDailyAdRewards = 5; // 1日の広告視聴による感想受け取り上限
  static const int maxStoredDeliveries = 50; // 通常の届いた感想保存上限
  static const int resetHourJst = 4; // 日次リセット時刻（日本時間 午前4時）

  // APIエンドポイント
  static const String openBdBareUrl = 'https://api.openbd.jp/v1/get';
  static const String googleBooksApiUrl = 'https://www.googleapis.com/books/v1/volumes';
  static const String ndlSearchOpenSearchUrl = 'https://ndlsearch.ndl.go.jp/api/opensearch';

  // Google Books APIキー（--dart-define での上書きも可能）
  static const String googleBooksApiKey = String.fromEnvironment(
    'GOOGLE_BOOKS_API_KEY',
    defaultValue: 'AIzaSyA9tPBYyUNIEg4IIdl31QF31snymAqoCpY',
  );

  /// ISBNから直接Google Booksの表紙画像URLを生成（APIキー不要・高信頼性）
  static String getDirectCoverUrlByIsbn(String isbn) {
    final cleanIsbn = isbn.replaceAll(RegExp(r'[\s\-]'), '');
    return 'https://books.google.com/books/content?vid=isbn$cleanIsbn&printsec=frontcover&img=1&zoom=1';
  }
}
