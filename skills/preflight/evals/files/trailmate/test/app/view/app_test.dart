import 'package:flutter_test/flutter_test.dart';
import 'package:trailmate/app/app.dart';
import 'package:trailmate/trails/view/record_hike_page.dart';

void main() {
  group('App', () {
    testWidgets('renders RecordHikePage', (tester) async {
      await tester.pumpWidget(const App());
      expect(find.byType(RecordHikePage), findsOneWidget);
    });
  });
}
