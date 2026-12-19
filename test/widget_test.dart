import 'package:book_serendipity/app.dart';
import 'package:book_serendipity/features/bookshelf/data/bookshelf_repository.dart';
import 'package:book_serendipity/features/bookshelf/presentation/bookshelf_screen.dart';
import 'package:book_serendipity/features/delivery/data/delivery_repository.dart';
import 'package:book_serendipity/features/review/data/ad_service.dart';
import 'package:book_serendipity/features/review/data/review_repository.dart';
import 'package:book_serendipity/features/review/presentation/exchange_result_screen.dart';
import 'package:book_serendipity/features/review/presentation/exchange_screen.dart';
import 'package:book_serendipity/features/review/presentation/widgets/mock_rewarded_ad_dialog.dart';
import 'package:book_serendipity/shared/presentation/widgets/spoiler_review_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _StubAdService implements AdService {
  final bool shouldComplete;
  const _StubAdService(this.shouldComplete);

  @override
  Future<bool> showRewardedAd() async => shouldComplete;
}

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: BookSerendipityApp(),
      ),
    );

    // スプラッシュ画面の初期タイマー（400ms）を進める
    await tester.pump(const Duration(milliseconds: 500));
    // ホーム画面遷移後の配信タイマー（200ms）を進める
    await tester.pump(const Duration(milliseconds: 500));

    // アプリが正常に初期化され起動していることを確認
    expect(find.byType(BookSerendipityApp), findsOneWidget);
  });

  testWidgets('SpoilerReviewView ネタバレ表示同意テスト', (WidgetTester tester) async {
    const secretText = '犯人はヤスでした。';

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SpoilerReviewView(
            reviewText: secretText,
            isSpoiler: true,
          ),
        ),
      ),
    );

    // ネタバレ警告が表示され、感想本文は非表示
    expect(find.text('この感想にはネタバレが含まれています'), findsOneWidget);
    expect(find.text('同意して感想を表示する'), findsOneWidget);
    expect(find.text(secretText), findsNothing);

    // 同意ボタンをタップ
    await tester.tap(find.text('同意して感想を表示する'));
    await tester.pump();

    // 本文が表示され、警告カードは消える
    expect(find.text(secretText), findsOneWidget);
    expect(find.text('ネタバレを含む感想'), findsOneWidget);
    expect(find.text('この感想にはネタバレが含まれています'), findsNothing);

    // 「隠す」をタップして再非表示
    await tester.tap(find.text('隠す'));
    await tester.pump();

    // 再度警告に戻る
    expect(find.text('この感想にはネタバレが含まれています'), findsOneWidget);
    expect(find.text(secretText), findsNothing);
  });

  testWidgets('MockRewardedAdDialog カウントダウン完了およびキャンセルテスト', (WidgetTester tester) async {
    bool? dialogResult;

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () async {
                dialogResult = await MockRewardedAdDialog.show(context, durationSeconds: 2);
              },
              child: const Text('開く'),
            ),
          ),
        ),
      ),
    );

    // 1回目: 途中キャンセル
    await tester.tap(find.text('開く'));
    await tester.pump();
    expect(find.text('テスト用リワード広告'), findsOneWidget);
    expect(find.text('残り 2 秒'), findsOneWidget);
    expect(find.text('途中で閉じる（受け取れません）'), findsOneWidget);

    await tester.tap(find.text('途中で閉じる（受け取れません）'));
    await tester.pumpAndSettle();
    expect(dialogResult, isFalse);

    // 2回目: 視聴完了
    await tester.tap(find.text('開く'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('視聴完了'), findsOneWidget);
    expect(find.text('感想を受け取る'), findsOneWidget);

    await tester.tap(find.text('感想を受け取る'));
    await tester.pumpAndSettle();
    expect(dialogResult, isTrue);
  });

  testWidgets('ExchangeScreen 広告視聴で感想GETと1日5回上限UIテスト', (WidgetTester tester) async {
    final mockDeliveryRepo = MockDeliveryRepository();
    final mockReviewRepo = MockReviewRepository(deliveryRepo: mockDeliveryRepo);
    final mockBookshelfRepo = MockBookshelfRepository();

    final router = GoRouter(
      initialLocation: '/exchange',
      routes: [
        GoRoute(
          path: '/exchange',
          builder: (context, state) => const ExchangeScreen(),
          routes: [
            GoRoute(
              path: 'result',
              builder: (context, state) => ExchangeResultScreen(
                delivery: state.extra as dynamic,
                isAdReward: state.uri.queryParameters['source'] == 'ad',
              ),
            ),
          ],
        ),
        GoRoute(
          path: '/home',
          builder: (context, state) => const Scaffold(body: Text('HOME')),
        ),
      ],
    );

    // 視聴キャンセル時は回数が増えずSnackBarが表示される
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          deliveryRepositoryProvider.overrideWithValue(mockDeliveryRepo),
          reviewRepositoryProvider.overrideWithValue(mockReviewRepo),
          bookshelfRepositoryProvider.overrideWithValue(mockBookshelfRepo),
          adServiceProvider.overrideWithValue(const _StubAdService(false)),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('広告を見て誰かの感想をGET'), findsOneWidget);
    expect(find.text('本日の広告視聴: 0 / 5 回'), findsOneWidget);
    expect(find.text('あと 5 回可能'), findsOneWidget);

    await tester.tap(find.text('広告を見て感想を受け取る'));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('広告の視聴がキャンセルされました。感想は受け取れませんでした。'), findsOneWidget);
    expect(find.text('本日の広告視聴: 0 / 5 回'), findsOneWidget);

    // 視聴完了時は感想を受け取り結果画面へ遷移し、回数が増える
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          deliveryRepositoryProvider.overrideWithValue(mockDeliveryRepo),
          reviewRepositoryProvider.overrideWithValue(mockReviewRepo),
          bookshelfRepositoryProvider.overrideWithValue(mockBookshelfRepo),
          adServiceProvider.overrideWithValue(const _StubAdService(true)),
        ],
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));

    await tester.tap(find.text('広告を見て感想を受け取る'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('感想が届きました！'), findsOneWidget);
    expect(find.text('広告のごほうびとして、誰かの読書体験をお届けします'), findsOneWidget);
    expect(find.text('感想交換に戻る'), findsOneWidget);

    await tester.ensureVisible(find.text('感想交換に戻る'));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text('感想交換に戻る'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('本日の広告視聴: 1 / 5 回'), findsOneWidget);
    expect(find.text('あと 4 回可能'), findsNWidgets(2));

    // 残り4回（合計5回）を受け取ると上限到達状態になる
    for (var i = 0; i < 4; i++) {
      await tester.ensureVisible(find.text('広告を見て感想を受け取る'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('広告を見て感想を受け取る'));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));

      await tester.ensureVisible(find.text('感想交換に戻る'));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(find.text('感想交換に戻る'));
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
    }

    expect(find.text('本日の広告視聴: 5 / 5 回'), findsOneWidget);
    expect(find.text('上限に達しました（朝4時更新）'), findsOneWidget);
    expect(find.text('本日の受け取り上限に達しました'), findsOneWidget);
  });

  testWidgets('BookshelfScreen 本棚内検索・結果なしクリアUIテスト', (WidgetTester tester) async {
    final mockBookshelfRepo = MockBookshelfRepository();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          bookshelfRepositoryProvider.overrideWithValue(mockBookshelfRepo),
        ],
        child: const MaterialApp(
          home: BookshelfScreen(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));

    // 初期表示で複数冊表示されている
    expect(find.text('こころ'), findsOneWidget);
    expect(find.text('ノルウェイの森'), findsOneWidget);

    // 検索欄に「夏目」を入力して絞り込む
    final searchField = find.byType(TextField);
    await tester.enterText(searchField, '夏目');
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('検索結果: 1 件'), findsOneWidget);
    expect(find.text('こころ'), findsOneWidget);
    expect(find.text('ノルウェイの森'), findsNothing);

    // 存在しないワードを入力すると結果なしビューが表示される
    await tester.enterText(searchField, '存在しない本タイトルXYZ');
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('「存在しない本タイトルXYZ」に一致する本がありません'), findsOneWidget);
    expect(find.text('検索条件をクリア'), findsOneWidget);

    // クリアボタンで全件表示に戻る
    await tester.tap(find.text('検索条件をクリア'));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('こころ'), findsOneWidget);
    expect(find.text('ノルウェイの森'), findsOneWidget);
  });
}
