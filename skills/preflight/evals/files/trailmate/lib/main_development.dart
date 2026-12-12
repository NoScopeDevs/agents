import 'package:trailmate/app/app.dart';
import 'package:trailmate/bootstrap.dart';
import 'package:trailmate/config/app_config.dart';

Future<void> main() async {
  await bootstrap(() => const App(), config: AppConfig.development);
}
