import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/src/messages.g.dart',
    kotlinOut: 'android/src/main/kotlin/dev/example/step_counter/Messages.g.kt',
    kotlinOptions: KotlinOptions(package: 'dev.example.step_counter'),
    swiftOut: 'ios/Classes/Messages.g.swift',
    cppHeaderOut: 'windows/messages.g.h',
    cppSourceOut: 'windows/messages.g.cpp',
    cppOptions: CppOptions(namespace: 'step_counter'),
  ),
)
@HostApi()
abstract class StepCounterApi {
  bool isAvailable();

  int getStepsToday();
}
