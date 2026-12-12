import 'package:flutter/material.dart';
import 'package:secure_clipboard/secure_clipboard.dart';

void main() => runApp(const MaterialApp(home: CopyPage()));

class CopyPage extends StatelessWidget {
  const CopyPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ElevatedButton(
          onPressed: () => SecureClipboard().copy('hunter2'),
          child: const Text('Copy password'),
        ),
      ),
    );
  }
}
