import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sanglimsoft_design/sanglimsoft_design.dart';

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
          AboutTiles(
            appName: name,
            sourceUrl: AppInfo.sourceUrl,
            organizationUrl: AppInfo.organizationUrl,
            supportEmail: AppInfo.supportEmail,
          ),
        ],
      ),
    );
  }
}
