import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/app_info.dart';
import '../../core/strings.dart';
import '../../data/providers.dart';
import '../dialogs.dart';
import 'privacy_page.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t;
    final name = t(AppInfo.nameEn, AppInfo.nameKo);
    final data = ref.watch(dataProvider);
    final notifier = ref.read(dataProvider.notifier);
    return Scaffold(
      appBar: AppBar(title: Text(t('Settings', '설정'))),
      body: ListView(
        children: [
          SwitchListTile(
            title: Text(t('Large text', '큰 글씨')),
            value: data.largeText,
            onChanged: notifier.setLargeText,
          ),
          SwitchListTile(
            title: Text(t('Group by category', '분류별 묶기')),
            value: data.groupByCategory,
            onChanged: notifier.setGroupByCategory,
          ),
          ListTile(
            title: Text(t('Clear input history', '입력 기록 지우기')),
            subtitle: Text(t('Used for suggestions', '자동완성에 쓰입니다')),
            enabled: data.history.entries.isNotEmpty,
            onTap: () async {
              final yes = await confirm(
                context,
                title: t('Clear input history?', '입력 기록을 지울까요?'),
                action: t('Clear', '지우기'),
              );
              if (yes) notifier.clearHistory();
            },
          ),
          const Divider(),
          ListTile(
            title: Text(t('Privacy', '개인정보 처리방침')),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const PrivacyPage()),
            ),
          ),
          ListTile(
            title: Text(t('Source code', '소스 코드')),
            subtitle: const Text(AppInfo.sourceUrl),
            onTap: () => _open(context, Uri.parse(AppInfo.sourceUrl)),
          ),
          ListTile(
            title: Text(t('More open-source apps', '다른 오픈소스 앱')),
            subtitle: const Text(AppInfo.organizationUrl),
            onTap: () => _open(context, Uri.parse(AppInfo.organizationUrl)),
          ),
          ListTile(
            title: Text(t('Contact', '문의')),
            subtitle: const Text(AppInfo.supportEmail),
            onTap: () => _open(
              context,
              Uri(
                scheme: 'mailto',
                path: AppInfo.supportEmail,
                query: 'subject=${Uri.encodeComponent(name)}',
              ),
            ),
          ),
          ListTile(
            title: Text(t('Open-source licenses', '오픈소스 라이선스')),
            onTap: () =>
                showLicensePage(context: context, applicationName: name),
          ),
        ],
      ),
    );
  }

  Future<void> _open(BuildContext context, Uri uri) async {
    final messenger = ScaffoldMessenger.of(context);
    var opened = false;
    try {
      opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } on Exception {
      opened = false;
    }
    if (!opened) {
      messenger.showSnackBar(
        SnackBar(content: Text(uri.scheme == 'mailto' ? uri.path : '$uri')),
      );
    }
  }
}
