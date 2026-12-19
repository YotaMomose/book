import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';

/// モック用リワード広告ダイアログ
///
/// 実際の AdMob リワード広告の視聴フロー（再生カウントダウン → 完了後に閉じて報酬獲得）を
/// 再現します。カウントダウン完了前に閉じた場合は `false` を返します。
class MockRewardedAdDialog extends StatefulWidget {
  final int durationSeconds;

  const MockRewardedAdDialog({
    super.key,
    this.durationSeconds = 3,
  });

  /// モック広告ダイアログを表示し、視聴完了で `true`、途中キャンセルで `false` を返す
  static Future<bool> show(
    BuildContext context, {
    int durationSeconds = 3,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => MockRewardedAdDialog(durationSeconds: durationSeconds),
    );
    return result ?? false;
  }

  @override
  State<MockRewardedAdDialog> createState() => _MockRewardedAdDialogState();
}

class _MockRewardedAdDialogState extends State<MockRewardedAdDialog> {
  late int _remainingSeconds;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _remainingSeconds = widget.durationSeconds;
    if (_remainingSeconds > 0) {
      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }
        setState(() {
          if (_remainingSeconds > 1) {
            _remainingSeconds--;
          } else {
            _remainingSeconds = 0;
            timer.cancel();
          }
        });
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  bool get _isCompleted => _remainingSeconds <= 0;

  double get _progress {
    if (widget.durationSeconds <= 0) return 1.0;
    return (widget.durationSeconds - _remainingSeconds) / widget.durationSeconds;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        backgroundColor: AppColors.surface,
        child: Padding(
          padding: const EdgeInsets.all(22.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceSecondary,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: const Text(
                      'テスト用リワード広告',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                  Text(
                    _isCompleted ? '視聴完了' : '残り $_remainingSeconds 秒',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: _isCompleted ? AppColors.success : AppColors.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // 広告コンテンツのプレースホルダー表示
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppColors.accentLight.withValues(alpha: 0.35),
                      AppColors.surfaceSecondary,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    Icon(
                      _isCompleted ? Icons.card_giftcard_rounded : Icons.ondemand_video_rounded,
                      size: 46,
                      color: _isCompleted ? AppColors.success : AppColors.primary,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _isCompleted ? '広告の視聴が完了しました！' : 'おすすめの本・サービスの広告再生中...',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _isCompleted
                          ? '下のボタンから誰かの感想を受け取れます'
                          : 'あと $_remainingSeconds 秒視聴すると感想を1つ受け取れます',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: _progress,
                  minHeight: 6,
                  backgroundColor: AppColors.surfaceSecondary,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    _isCompleted ? AppColors.success : AppColors.primary,
                  ),
                ),
              ),
              const SizedBox(height: 20),

              if (_isCompleted)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => Navigator.of(context).pop(true),
                    icon: const Icon(Icons.mark_email_read_outlined, size: 18),
                    label: const Text('感想を受け取る'),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      backgroundColor: AppColors.primary,
                    ),
                  ),
                )
              else
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(false),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: const Text('途中で閉じる（受け取れません）'),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
