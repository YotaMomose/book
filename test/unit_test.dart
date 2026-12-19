import 'package:book_serendipity/core/constants/app_constants.dart';
import 'package:book_serendipity/core/exceptions/app_exception.dart';
import 'package:book_serendipity/core/utils/date_utils.dart';
import 'package:book_serendipity/features/bookshelf/application/bookshelf_notifier.dart';
import 'package:book_serendipity/features/bookshelf/data/book_api_service.dart';
import 'package:book_serendipity/features/bookshelf/data/builtin_books_catalog.dart';
import 'package:book_serendipity/features/bookshelf/domain/user_book.dart';
import 'package:book_serendipity/features/delivery/data/delivery_repository.dart';
import 'package:book_serendipity/features/delivery/domain/delivery.dart';
import 'package:book_serendipity/features/review/data/review_repository.dart';
import 'package:book_serendipity/features/review/domain/review.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Reviewバリデーションテスト', () {
    test('19文字以下の感想は無効', () {
      final text = 'あ' * (AppConstants.minReviewLength - 1);
      expect(Review.isValidLength(text), isFalse);
    });

    test('20文字の感想は有効（境界値）', () {
      final text = 'あ' * AppConstants.minReviewLength;
      expect(Review.isValidLength(text), isTrue);
    });

    test('2000文字の感想は有効（境界値）', () {
      final text = 'あ' * AppConstants.maxReviewLength;
      expect(Review.isValidLength(text), isTrue);
    });

    test('2001文字以上の感想は無効', () {
      final text = 'あ' * (AppConstants.maxReviewLength + 1);
      expect(Review.isValidLength(text), isFalse);
    });

    test('前後の空白を除いて20文字未満の場合は無効', () {
      const text = '   短いテキスト   ';
      expect(Review.isValidLength(text), isFalse);
    });
  });

  group('日本時間午前4時リセットテスト', () {
    test('午前3時59分は前日のアプリ日付として判定される', () {
      final dt = DateTime.utc(2026, 11, 14, 18, 59, 0);
      expect(AppDateUtils.getEffectiveDateString(dt), '2026-11-14');
    });

    test('午前4時00分は当日のアプリ日付として判定される', () {
      final dt = DateTime.utc(2026, 11, 14, 19, 0, 0);
      expect(AppDateUtils.getEffectiveDateString(dt), '2026-11-15');
    });
  });

  group('ISBNバーコード判定テスト', () {
    test('978で始まる13桁コードは日本の書籍ISBNとして有効', () {
      expect(BookApiService.isValidJapaneseBookIsbn('9784101001012'), isTrue);
      expect(BookApiService.isValidJapaneseBookIsbn('978-4-10-100101-2'), isTrue);
    });

    test('979で始まる13桁コードも有効', () {
      expect(BookApiService.isValidJapaneseBookIsbn('9791234567890'), isTrue);
    });

    test('192で始まる価格コードは除外される', () {
      expect(BookApiService.isValidJapaneseBookIsbn('1920193005204'), isFalse);
    });

    test('10桁コードや無効な文字列は除外される', () {
      expect(BookApiService.isValidJapaneseBookIsbn('4101001017'), isFalse);
      expect(BookApiService.isValidJapaneseBookIsbn('invalid'), isFalse);
    });
  });

  group('表紙画像URL自動生成テスト', () {
    test('ISBNから直接Google Books表紙URLを生成できる', () {
      final url = AppConstants.getDirectCoverUrlByIsbn('978-4-10-100101-2');
      expect(
        url,
        'https://books.google.com/books/content?vid=isbn9784101001012&printsec=frontcover&img=1&zoom=1',
      );
    });
  });

  group('内蔵カタログ検索テスト', () {
    test('夏目漱石で検索してこころ等の作品がヒットする', () {
      final results = BuiltinBooksCatalog.search('夏目漱石');
      expect(results, isNotEmpty);
      expect(results.any((b) => b.title == 'こころ'), isTrue);
      expect(results.first.thumbnailUrl, isNotNull);
    });

    test('村上春樹で検索してノルウェイの森がヒットする', () {
      final results = BuiltinBooksCatalog.search('村上春樹');
      expect(results, isNotEmpty);
      expect(results.any((b) => b.title.contains('ノルウェイの森')), isTrue);
    });

    test('人間失格で検索して太宰治の作品がヒットする', () {
      final results = BuiltinBooksCatalog.search('人間失格');
      expect(results, isNotEmpty);
      expect(results.first.author, '太宰 治');
    });
  });

  group('書籍検索APIハイブリッドテスト', () {
    test('空文字クエリは即時空リストを返す', () async {
      final apiService = BookApiService();
      final results = await apiService.searchBooksByKeyword('   ');
      expect(results, isEmpty);
    });

    test('キーワード検索で内蔵カタログと連携して即座に書籍が返る', () async {
      final apiService = BookApiService();
      final results = await apiService.searchBooksByKeyword('こころ');
      expect(results, isNotEmpty);
      expect(results.first.title, 'こころ');
      expect(results.first.thumbnailUrl, isNotNull);
    });
  });

  group('Enum変換テスト', () {
    test('ReadingStatusの相互変換', () {
      expect(ReadingStatus.fromCode('want_to_read'), ReadingStatus.wantToRead);
      expect(ReadingStatus.fromCode('reading'), ReadingStatus.reading);
      expect(ReadingStatus.fromCode('finished'), ReadingStatus.finished);
      expect(ReadingStatus.fromCode('unknown'), ReadingStatus.wantToRead);
    });

    test('DeliveryTypeの相互変換', () {
      expect(DeliveryType.fromCode('daily'), DeliveryType.daily);
      expect(DeliveryType.fromCode('exchange'), DeliveryType.exchange);
      expect(DeliveryType.fromCode('ad_reward'), DeliveryType.adReward);
      expect(DeliveryType.fromCode('unknown'), DeliveryType.daily);
    });

    test('ReviewモデルのisSpoilerフラグシリアライズテスト', () {
      final review = Review(
        id: 'rev_spoiler',
        uid: 'user_1',
        bookId: 'book_1',
        text: '主人公が最後に衝撃の告白をして物語は結末を迎えます。',
        bookTitle: 'サスペンス名作',
        bookAuthor: '名探偵',
        createdAt: DateTime(2026, 1, 1),
        isSpoiler: true,
      );
      final map = review.toMap();
      expect(map['isSpoiler'], isTrue);

      final restored = Review.fromMap(map);
      expect(restored.isSpoiler, isTrue);
    });

    test('DeliveryモデルのisSpoilerフラグシリアライズテスト', () {
      final delivery = Delivery(
        id: 'del_spoiler',
        reviewId: 'rev_1',
        type: DeliveryType.exchange,
        deliveredAt: DateTime(2026, 1, 1),
        reviewText: 'ラストのどんでん返しが本当に素晴らしかったです！',
        isSpoiler: true,
        bookId: 'book_1',
        bookTitle: '名作小説',
        bookAuthor: '作家',
      );
      final map = delivery.toMap();
      expect(map['isSpoiler'], isTrue);

      final restored = Delivery.fromMap(map);
      expect(restored.isSpoiler, isTrue);
    });

    test('UserBookモデルのisPublicおよびisSpoilerフラグシリアライズテスト', () {
      final userBook = UserBook(
        id: 'ub_1',
        uid: 'user_1',
        bookId: 'book_1',
        status: ReadingStatus.finished,
        source: BookSource.delivery,
        bookTitle: 'テスト本',
        bookAuthor: 'テスト著者',
        reviewText: '心温まる物語でした。',
        isPublic: true,
        isSpoiler: false,
        createdAt: DateTime(2026, 1, 1),
        updatedAt: DateTime(2026, 1, 2),
      );
      final map = userBook.toMap();
      expect(map['isPublic'], isTrue);
      expect(map['isSpoiler'], isFalse);
      expect(map['source'], 'delivery');

      final restored = UserBook.fromMap(map);
      expect(restored.isPublic, isTrue);
      expect(restored.isSpoiler, isFalse);
      expect(restored.source, BookSource.delivery);
      expect(restored.reviewText, '心温まる物語でした。');
    });

    test('BookSourceの相互変換テスト', () {
      expect(BookSource.fromCode('manual'), BookSource.manual);
      expect(BookSource.fromCode('delivery'), BookSource.delivery);
      expect(BookSource.fromCode('unknown'), BookSource.manual);
    });

    test('Google Books APIキー設定確認', () {
      expect(AppConstants.googleBooksApiKey, isNotEmpty);
      expect(AppConstants.googleBooksApiKey.startsWith('AIzaSy'), isTrue);
    });

    test('Google Books APIによる実検索テスト', () async {
      final service = BookApiService();
      // 内蔵カタログにないキーワードでGoogle Books API実検索を検証
      final books = await service.searchBooksByKeyword('Flutterプログラミング');
      expect(books, isNotEmpty);
      expect(books.any((b) => b.title.contains('Flutter')), isTrue);
    });
  });

  group('広告視聴での感想受け取りテスト', () {
    test('1日5回まで受け取れ、6回目でAdRewardLimitExceptionが発生し、翌朝4時にリセットされる', () async {
      // 2026-12-13 10:00 JST (= 2026-12-13 01:00 UTC)
      var currentNow = DateTime.utc(2026, 12, 13, 1, 0);
      final deliveryRepo = MockDeliveryRepository();
      final reviewRepo = MockReviewRepository(
        deliveryRepo: deliveryRepo,
        nowProvider: () => currentNow,
      );

      expect(await reviewRepo.getTodayAdRewardCount(), 0);

      // 5回まで受け取れる
      for (var i = 1; i <= AppConstants.maxDailyAdRewards; i++) {
        final delivery = await reviewRepo.claimAdRewardReview();
        expect(delivery, isNotNull);
        expect(delivery!.type, DeliveryType.adReward);
        expect(await reviewRepo.getTodayAdRewardCount(), i);
      }

      // 手紙箱に保存されていることを確認（初期デモ1件 + 広告5件 = 6件）
      final history = await deliveryRepo.getDeliveryHistory();
      expect(history.length, 6);

      // 6回目は上限エラー
      await expectLater(
        reviewRepo.claimAdRewardReview(),
        throwsA(isA<AdRewardLimitException>()),
      );

      // 感想交換枠とは別枠であるため、感想交換は引き続き可能
      final exchangeDelivery = await reviewRepo.submitAndExchangeReview(
        bookId: 'book_test',
        text: 'これは感想交換用のテスト感想テキストです。20文字以上あります。',
        bookTitle: 'テスト書籍',
        bookAuthor: 'テスト著者',
      );
      expect(exchangeDelivery, isNotNull);
      expect(exchangeDelivery!.type, DeliveryType.exchange);

      // 翌日の午前3時59分 JST (= 2026-12-13 18:59 UTC) はまだリセットされない
      currentNow = DateTime.utc(2026, 12, 13, 18, 59);
      expect(await reviewRepo.getTodayAdRewardCount(), AppConstants.maxDailyAdRewards);

      // 翌日の午前4時00分 JST (= 2026-12-13 19:00 UTC) に0回へリセットされる
      currentNow = DateTime.utc(2026, 12, 13, 19, 0);
      expect(await reviewRepo.getTodayAdRewardCount(), 0);
      final nextDayDelivery = await reviewRepo.claimAdRewardReview();
      expect(nextDayDelivery, isNotNull);
      expect(await reviewRepo.getTodayAdRewardCount(), 1);
    });
  });

  group('自分の本棚内検索フィルタリングテスト', () {
    final now = DateTime(2026, 12, 13);
    final sampleBooks = [
      UserBook(
        id: '1',
        uid: 'u1',
        bookId: '9784101001012',
        status: ReadingStatus.finished,
        bookTitle: 'こころ',
        bookAuthor: '夏目 漱石',
        bookIsbn: '9784101001012',
        reviewText: '人間の内面を描き切った近代文学の傑作。',
        createdAt: now,
        updatedAt: now,
      ),
      UserBook(
        id: '2',
        uid: 'u1',
        bookId: '9784062748681',
        status: ReadingStatus.reading,
        bookTitle: 'ノルウェイの森',
        bookAuthor: '村上 春樹',
        bookIsbn: '9784062748681',
        reviewText: '静かな余韻が残る青春小説。',
        createdAt: now,
        updatedAt: now,
      ),
      UserBook(
        id: '3',
        uid: 'u1',
        bookId: '9784480091234',
        status: ReadingStatus.wantToRead,
        bookTitle: 'アイデアのつくり方',
        bookAuthor: 'ジェームス・W・ヤング',
        bookIsbn: '9784480091234',
        createdAt: now,
        updatedAt: now,
      ),
    ];

    test('空文字クエリでは全件が返る', () {
      expect(filterUserBooks(sampleBooks, '').length, 3);
      expect(filterUserBooks(sampleBooks, '   ').length, 3);
    });

    test('タイトル・著者名・感想・ISBNで検索できる', () {
      expect(filterUserBooks(sampleBooks, '夏目').map((b) => b.id), ['1']);
      expect(filterUserBooks(sampleBooks, '青春小説').map((b) => b.id), ['2']);
      expect(filterUserBooks(sampleBooks, '978-4-10-100101-2').map((b) => b.id), ['1']);
    });

    test('ひらがな・カタカナ・全角半角の表記ゆれを吸収してヒットする', () {
      expect(filterUserBooks(sampleBooks, 'ココロ').map((b) => b.id), ['1']);
      expect(filterUserBooks(sampleBooks, 'のるうぇい').map((b) => b.id), ['2']);
      expect(filterUserBooks(sampleBooks, 'ｗ・やんぐ').map((b) => b.id), ['3']);
    });

    test('スペース区切りのAND検索ができる', () {
      expect(filterUserBooks(sampleBooks, '夏目 傑作').map((b) => b.id), ['1']);
      expect(filterUserBooks(sampleBooks, '夏目 青春小説'), isEmpty);
    });
  });
}
