import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../features/auth/presentation/splash_screen.dart';
import '../../features/bookshelf/presentation/barcode_scanner_screen.dart';
import '../../features/bookshelf/presentation/book_add_screen.dart';
import '../../features/bookshelf/presentation/book_detail_screen.dart';
import '../../features/bookshelf/presentation/bookshelf_screen.dart';
import '../../features/delivery/domain/delivery.dart';
import '../../features/delivery/presentation/delivery_detail_screen.dart';
import '../../features/delivery/presentation/delivery_history_screen.dart';
import '../../features/delivery/presentation/home_screen.dart';
import '../../features/review/presentation/exchange_result_screen.dart';
import '../../features/review/presentation/exchange_screen.dart';
import '../../features/review/presentation/review_submit_screen.dart';
import '../../features/settings/presentation/favorites_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';

final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

/// アプリ全体のルーター構成
final GoRouter appRouter = GoRouter(
  navigatorKey: rootNavigatorKey,
  initialLocation: '/splash',
  routes: [
    // スプラッシュ画面
    GoRoute(
      path: '/splash',
      builder: (context, state) => const SplashScreen(),
    ),

    // ボトムナビゲーション付きのメインシェル
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) {
        return ScaffoldWithNavBar(navigationShell: navigationShell);
      },
      branches: [
        // タブ 1: ホーム
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/home',
              builder: (context, state) => const HomeScreen(),
              routes: [
                GoRoute(
                  path: 'history',
                  builder: (context, state) => const DeliveryHistoryScreen(),
                ),
                GoRoute(
                  path: 'delivery/:id',
                  builder: (context, state) {
                    final delivery = state.extra as Delivery?;
                    if (delivery != null) {
                      return DeliveryDetailScreen(delivery: delivery);
                    }
                    return const Scaffold(body: Center(child: Text('データが見つかりません')));
                  },
                ),
              ],
            ),
          ],
        ),

        // タブ 2: 本棚
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/bookshelf',
              builder: (context, state) => const BookshelfScreen(),
              routes: [
                GoRoute(
                  path: 'book/:id',
                  builder: (context, state) {
                    final bookId = state.pathParameters['id'] ?? '';
                    return BookDetailScreen(bookId: bookId);
                  },
                ),
                GoRoute(
                  path: 'add',
                  builder: (context, state) => const BookAddScreen(),
                  routes: [
                    GoRoute(
                      path: 'scan',
                      builder: (context, state) => const BarcodeScannerScreen(),
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),

        // タブ 3: 感想交換
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/exchange',
              builder: (context, state) => const ExchangeScreen(),
              routes: [
                GoRoute(
                  path: 'submit/:bookId',
                  builder: (context, state) {
                    final bookId = state.pathParameters['bookId'] ?? '';
                    return ReviewSubmitScreen(bookId: bookId);
                  },
                ),
                GoRoute(
                  path: 'result',
                  builder: (context, state) {
                    final delivery = state.extra as Delivery?;
                    final isAdReward = state.uri.queryParameters['source'] == 'ad';
                    return ExchangeResultScreen(
                      delivery: delivery,
                      isAdReward: isAdReward,
                    );
                  },
                ),
              ],
            ),
          ],
        ),

        // タブ 4: 設定
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/settings',
              builder: (context, state) => const SettingsScreen(),
              routes: [
                GoRoute(
                  path: 'favorites',
                  builder: (context, state) => const FavoritesScreen(),
                ),
              ],
            ),
          ],
        ),
      ],
    ),
  ],
);

/// ボトムナビゲーションバー付きのレイアウト
class ScaffoldWithNavBar extends StatelessWidget {
  const ScaffoldWithNavBar({
    required this.navigationShell,
    super.key,
  });

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: navigationShell.currentIndex,
        onDestinationSelected: (int index) {
          navigationShell.goBranch(
            index,
            initialLocation: index == navigationShell.currentIndex,
          );
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'ホーム',
          ),
          NavigationDestination(
            icon: Icon(Icons.book_outlined),
            selectedIcon: Icon(Icons.book_rounded),
            label: '本棚',
          ),
          NavigationDestination(
            icon: Icon(Icons.swap_calls_outlined),
            selectedIcon: Icon(Icons.swap_calls_rounded),
            label: '感想交換',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings_rounded),
            label: '設定',
          ),
        ],
      ),
    );
  }
}
