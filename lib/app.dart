import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sanglimsoft_design/sanglimsoft_design.dart';

import 'data/providers.dart';
import 'features/home/home_page.dart';

/// Extra text size of the large text mode, on top of the system setting.
const largeTextFactor = 1.35;

class App extends ConsumerWidget {
  const App({super.key, this.damaged = false, this.locale});

  /// The saved file could not be read at start.
  final bool damaged;

  final Locale? locale;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final large = ref.watch(dataProvider.select((d) => d.largeText));
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: locale,
      supportedLocales: const [Locale('en'), Locale('ko')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: sanglimTheme(Brightness.light),
      darkTheme: sanglimTheme(Brightness.dark),
      builder: (context, child) {
        final media = MediaQuery.of(context);
        final scale = media.textScaler.scale(16) / 16;
        return GestureDetector(
          onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
          child: MediaQuery(
            data: large
                ? media.copyWith(
                    textScaler: TextScaler.linear(scale * largeTextFactor),
                  )
                : media,
            child: child!,
          ),
        );
      },
      home: HomePage(damaged: damaged),
    );
  }
}
