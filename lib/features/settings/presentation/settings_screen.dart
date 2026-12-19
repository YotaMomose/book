import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../auth/application/auth_notifier.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authNotifierProvider);
    final uid = authState.value ?? '未ログイン';

    return Scaffold(
      appBar: AppBar(
        title: const Text('設定'),
      ),
      body: ListView(
        children: [
          const SizedBox(height: 12),

          // アカウントセクション
          _buildSectionHeader('アカウント'),
          ListTile(
            leading: const Icon(Icons.account_circle_outlined, color: AppColors.primary),
            title: const Text('ユーザー認証'),
            subtitle: Text('匿名アカウント (UID: ${uid.length > 8 ? uid.substring(0, 8) : uid}...)'),
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.surfaceSecondary,
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Text('匿名利用中', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.link_rounded, color: AppColors.textSecondary),
            title: const Text('アカウント連携（Apple / メール）'),
            subtitle: const Text('将来のアップデートでデータ引き継ぎに対応予定です'),
            enabled: false,
          ),

          const Divider(),

          // 保存・データセクション
          _buildSectionHeader('データ・保存'),
          ListTile(
            leading: const Icon(Icons.favorite_rounded, color: AppColors.favorite),
            title: const Text('お気に入りの感想一覧'),
            subtitle: const Text('大切に保管した感想を見返す（上限なし）'),
            trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.textTertiary),
            onTap: () => context.push('/settings/favorites'),
          ),

          const Divider(),

          // アプリについて
          _buildSectionHeader('アプリについて'),
          ListTile(
            leading: const Icon(Icons.info_outline_rounded, color: AppColors.textSecondary),
            title: const Text('コンセプト'),
            subtitle: const Text(AppConstants.appTagline),
            onTap: () => _showConceptDialog(context),
          ),
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined, color: AppColors.textSecondary),
            title: const Text('プライバシーと匿名性'),
            subtitle: const Text('読書記録は完全非公開、感想は完全匿名で配信されます'),
            onTap: () => _showPrivacyDialog(context),
          ),
          const ListTile(
            leading: Icon(Icons.smartphone_outlined, color: AppColors.textSecondary),
            title: Text('バージョン'),
            subtitle: Text('1.0.0 (MVP)'),
          ),

          const SizedBox(height: 32),
          Center(
            child: Text(
              '${AppConstants.appName}\n© 2026 Book Serendipity Project',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11, color: AppColors.textTertiary, height: 1.5),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: AppColors.accent,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  void _showConceptDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(AppConstants.appName),
        content: const Text(
          '「本との偶然の出会い」\n\n'
          '自分が普段なら手に取らないような本や、自分とは異なる価値観を持つ人の読書体験に出会えるアプリです。\n\n'
          'SNSのフォロワー数やいいね数を競うのではなく、毎日1通届く感想や、感想の交換を通じて、静かで偶然のつながりをお楽しみください。',
          style: TextStyle(height: 1.6, fontSize: 13),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('閉じる')),
        ],
      ),
    );
  }

  void _showPrivacyDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('プライバシー方針'),
        content: const Text(
          '・本棚や読書記録はあなただけの完全非公開です。他者があなたの本棚を閲覧することはできません。\n\n'
          '・感想交換や毎日配信で届く感想は完全匿名です。投稿者のアカウント情報や個人情報は一切送信・表示されません。\n\n'
          '・安心して読書記録と感想の共有をお楽しみいただけます。',
          style: TextStyle(height: 1.6, fontSize: 13),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('閉じる')),
        ],
      ),
    );
  }
}
