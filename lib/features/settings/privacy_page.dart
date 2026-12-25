import 'package:flutter/material.dart';

import '../../core/app_info.dart';
import '../../core/strings.dart';

class PrivacyPage extends StatelessWidget {
  const PrivacyPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(context.t('Privacy', '개인정보 처리방침'))),
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: SafeArea(
        child: Text(
          context.t(
            'This app does not collect or send any personal data. It has no '
                'accounts, ads or analytics.\n\n'
                'Your lists, input history and settings are stored only on '
                'this device. Deleting the app removes them; your device '
                'backup may include a copy according to your system '
                'settings.\n\n'
                'A list leaves the app only when you share or copy it '
                'yourself.\n\n'
                'Questions: ${AppInfo.supportEmail}',
            '이 앱은 개인정보를 수집하거나 전송하지 않습니다. 계정, 광고, 이용 분석이 '
                '없습니다.\n\n'
                '목록, 입력 기록, 설정은 이 기기에만 저장됩니다. 앱을 삭제하면 함께 '
                '지워지며, 기기의 백업 설정에 따라 백업본에 포함될 수 있습니다.\n\n'
                '목록은 직접 공유하거나 복사할 때만 앱 밖으로 나갑니다.\n\n'
                '문의: ${AppInfo.supportEmail}',
          ),
        ),
      ),
    ),
  );
}
