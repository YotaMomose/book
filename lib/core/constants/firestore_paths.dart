/// Cloud Firestore のコレクション/サブコレクション パス定数
class FirestorePaths {
  const FirestorePaths._();

  static const String users = 'users';
  static const String books = 'books';
  static const String reviews = 'reviews';

  // サブコレクション名
  static const String userBooks = 'user_books';
  static const String deliveries = 'deliveries';

  // パス生成ヘルパー
  static String userDoc(String uid) => '$users/$uid';
  static String userBooksCollection(String uid) => '$users/$uid/$userBooks';
  static String userBookDoc(String uid, String bookId) => '$users/$uid/$userBooks/$bookId';
  static String deliveriesCollection(String uid) => '$users/$uid/$deliveries';
  static String deliveryDoc(String uid, String deliveryId) => '$users/$uid/$deliveries/$deliveryId';
  static String bookDoc(String bookId) => '$books/$bookId';
  static String reviewDoc(String reviewId) => '$reviews/$reviewId';
}
