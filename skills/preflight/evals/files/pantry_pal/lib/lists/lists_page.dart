import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:pantry_pal/data/pantry_api.dart';

class ListsPage extends StatefulWidget {
  const ListsPage({super.key, required this.api});

  final PantryApi api;

  @override
  State<ListsPage> createState() => _ListsPageState();
}

class _ListsPageState extends State<ListsPage> {
  List<String> _items = const [];

  @override
  void initState() {
    super.initState();
    widget.api.fetchItems('home').then((items) {
      setState(() => _items = items);
    });
  }

  Future<void> _scan() async {
    final barcode = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (context) => MobileScanner(
          onDetect: (capture) {
            Navigator.of(context).pop(capture.barcodes.first.rawValue);
          },
        ),
      ),
    );
    if (barcode != null) await widget.api.addItem('home', barcode);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Groceries')),
      body: ListView(
        children: [for (final item in _items) ListTile(title: Text(item))],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _scan,
        child: const Icon(Icons.qr_code_scanner),
      ),
    );
  }
}
