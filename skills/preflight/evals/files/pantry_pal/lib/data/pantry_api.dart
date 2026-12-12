import 'dart:convert';

import 'package:http/http.dart' as http;

class PantryApi {
  PantryApi({http.Client? client}) : _client = client ?? http.Client();

  static const _baseUrl = 'https://api.pantrypal.app/v1';

  final http.Client _client;

  Future<List<String>> fetchItems(String listId) async {
    final response = await _client.get(Uri.parse('$_baseUrl/lists/$listId'));
    print('GET /lists/$listId -> ${response.statusCode}');
    final body = jsonDecode(response.body) as Map<String, dynamic>;
    return (body['items'] as List).cast<String>();
  }

  Future<void> addItem(String listId, String barcode) async {
    await _client.post(
      Uri.parse('$_baseUrl/lists/$listId/items'),
      body: jsonEncode({'barcode': barcode}),
    );
  }
}
