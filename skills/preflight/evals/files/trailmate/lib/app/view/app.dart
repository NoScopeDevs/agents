import 'package:flutter/material.dart';
import 'package:trailmate/l10n/l10n.dart';
import 'package:trailmate/trails/view/record_hike_page.dart';

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: ThemeData(colorSchemeSeed: const Color(0xFF2E7D32)),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const RecordHikePage(),
    );
  }
}
