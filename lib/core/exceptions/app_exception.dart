// ignore_for_file: use_super_parameters

/// アプリケーション共通の例外クラス
sealed class AppException implements Exception {
  final String message;
  final String? code;
  const AppException(this.message, {this.code});

  @override
  String toString() => message;
}

class NetworkException extends AppException {
  const NetworkException([String message = 'ネットワーク通信に失敗しました。接続環境をご確認ください。', String? code])
      : super(message, code: code);
}

class AuthException extends AppException {
  const AuthException([String message = '認証処理に失敗しました。', String? code])
      : super(message, code: code);
}

class BookNotFoundException extends AppException {
  const BookNotFoundException([String message = '書籍情報が見つかりませんでした。', String? code])
      : super(message, code: code);
}

class ReviewException extends AppException {
  const ReviewException([String message = '感想の形式が正しくありません。', String? code])
      : super(message, code: code);
}

class ReviewExchangeLimitException extends AppException {
  const ReviewExchangeLimitException([String message = '本日の交換上限（5件）に達しました。明日また交換できます。', String? code])
      : super(message, code: code);
}

class AdRewardLimitException extends AppException {
  const AdRewardLimitException([String message = '本日の広告視聴での受け取り上限（5件）に達しました。明日また受け取れます。', String? code])
      : super(message, code: code);
}

class AdPlaybackException extends AppException {
  const AdPlaybackException([String message = '広告の視聴が完了しませんでした。最後まで視聴すると感想を受け取れます。', String? code])
      : super(message, code: code);
}

class DailyDeliveryAlreadyReceivedException extends AppException {
  const DailyDeliveryAlreadyReceivedException([String message = '本日の感想は既に受け取っています。', String? code])
      : super(message, code: code);
}

class ServerException extends AppException {
  const ServerException([String message = 'サーバー処理でエラーが発生しました。', String? code])
      : super(message, code: code);
}
