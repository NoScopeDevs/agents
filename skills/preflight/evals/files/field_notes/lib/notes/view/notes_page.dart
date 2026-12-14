import 'package:flutter/material.dart';
import 'package:field_notes/l10n/l10n.dart';
import 'package:field_notes/notes/data/notes_api.dart';

class NotesPage extends StatefulWidget {
  const NotesPage({required this.api, super.key});

  final NotesApi api;

  @override
  State<NotesPage> createState() => _NotesPageState();
}

class _NotesPageState extends State<NotesPage> {
  final _title = TextEditingController();
  final _body = TextEditingController();

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.notesTitle)),
      body: Column(
        children: [
          TextField(
            controller: _title,
            decoration: InputDecoration(labelText: l10n.noteTitleLabel),
          ),
          TextField(
            controller: _body,
            decoration: InputDecoration(labelText: l10n.noteBodyLabel),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => widget.api.save(_title.text, _body.text),
        label: Text(l10n.saveButtonLabel),
      ),
    );
  }
}
