import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pantry_pal/data/pantry_api.dart';
import 'package:pantry_pal/main.dart';

void main() {
  testWidgets('shows the groceries list', (tester) async {
    final client = MockClient((_) async => http.Response('{"items":[]}', 200));
    await tester.pumpWidget(PantryPalApp(api: PantryApi(client: client)));
    expect(find.text('Groceries'), findsOneWidget);
  });
}
