import 'package:flutter/widgets.dart';

/// The two languages of the app, picked next to where they are used.
extension Strings on BuildContext {
  String t(String en, String ko) =>
      Localizations.localeOf(this).languageCode == 'ko' ? ko : en;
}
