import 'package:field_notes/app/app.dart';
import 'package:field_notes/bootstrap.dart';

Future<void> main() async {
  await bootstrap(
    () => const App(apiBaseUrl: 'https://api.stg.fieldnotes.cloud'),
  );
}
