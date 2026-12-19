import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/router/app_router.dart';
import '../presentation/widgets/mock_rewarded_ad_dialog.dart';

/// リワード広告サービスの抽象インターフェース
///
/// 将来的に Google AdMob (`google_mobile_ads` の `RewardedAd`) へ
/// 差し替えられるように UI や業務ロジックから広告SDKを分離しています。
abstract class AdService {
  /// リワード広告を再生し、最後まで視聴して報酬付与条件を満たした場合は `true`、
  /// 途中でキャンセルまたは失敗した場合は `false` を返す。
  Future<bool> showRewardedAd();
}

/// テスト用モックリワード広告サービス
///
/// 実際の広告SDKの代わりに数秒間のモック広告ダイアログを表示します。
/// テスト環境などで Navigator Context が利用できない場合は、待機なしで `true` を返します。
class MockAdService implements AdService {
  final int durationSeconds;

  const MockAdService({this.durationSeconds = 3});

  @override
  Future<bool> showRewardedAd() async {
    final context = rootNavigatorKey.currentContext;
    if (context == null || !context.mounted) {
      return true;
    }
    return await MockRewardedAdDialog.show(
      context,
      durationSeconds: durationSeconds,
    );
  }
}

final adServiceProvider = Provider<AdService>((ref) {
  return const MockAdService();
});
