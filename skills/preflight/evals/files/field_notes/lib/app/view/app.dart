import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:field_notes/l10n/l10n.dart';
import 'package:field_notes/notes/data/notes_api.dart';
import 'package:field_notes/notes/view/notes_page.dart';

class App extends StatelessWidget {
  const App({required this.apiBaseUrl, super.key});

  final String apiBaseUrl;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      theme: ThemeData(colorSchemeSeed: const Color(0xFF00695C)),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: NotesPage(
        api: NotesApi(Dio(BaseOptions(baseUrl: apiBaseUrl))),
      ),
    );
  }
}
