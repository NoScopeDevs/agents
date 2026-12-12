---
name: flutter-plugin-pigeon-migration
description: >-
  Step-by-step guide for migrating Flutter plugins from manual MethodChannel
  implementations to Pigeon. Use when migrating MethodChannels or EventChannels,
  setting up Pigeon, or defining type-safe APIs in any Flutter plugin context.
license: MIT
compatibility: Flutter plugins targeting Android (Kotlin/Java), iOS/macOS (Swift/ObjC), Windows (C++), Linux (GObject).
---

# Flutter Plugin Pigeon Migration

Pigeon generates type-safe platform channel code from one Dart definition file,
replacing MethodChannel string dispatch and Map-based serialization on every
platform.

## When to migrate

- MethodChannel/EventChannel calls are scattered across Dart and native code
- Arguments are `Map<String, Object?>` decoded by hand on each platform
- Adding a platform means duplicating dispatch and serialization logic
- You want the compiler to catch Dart/native mismatches

This skill covers Pigeon's **platform channels** output, where a MethodChannel
migration lands. For **Native Interop** (FFI/JNI, preview, Android, iOS, and
macOS only), follow the `native_interop_guide.md` that ships with `pigeon`.

| Before                         | After                              |
| ------------------------------ | ---------------------------------- |
| MethodChannel("my_plugin")     | ExampleHostApi() (generated)       |
| invokeMethod("doThing", {...}) | api.doThing(arg)(typed)            |
| setMethodCallHandler { ... }   | class Impl: ExampleHostApi (typed) |
| Map decoding on every platform | generated serialization everywhere |

## Step 1: Audit existing channels

Before touching code, list:

- channel names (e.g., `"com.example/my_plugin"`)
- method names with argument and return types
- EventChannels (streaming)
- native-to-Dart callbacks (these become `@FlutterApi`)

## Step 2: Add Pigeon

```bash
flutter pub add pigeon --dev
mkdir pigeons
```

Pigeon 30 needs Dart 3.12 (Flutter 3.44) or later; on an older SDK, pub picks
an older Pigeon whose generated code can differ from these examples.
Definitions live in `pigeons/`; generated files get a `.g.dart` / `.g.swift` /
`.g.kt` suffix.

## Step 3: Write the definition file

Create `pigeons/messages.dart`. It holds **only declarations**: no
implementations, no imports from `lib/`.

```dart
import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/src/messages.g.dart',
    // One block per supported platform; see reference.md for each.
    kotlinOut: 'android/src/main/kotlin/com/example/my_plugin/Messages.g.kt',
    kotlinOptions: KotlinOptions(package: 'com.example.my_plugin'),
    swiftOut: 'ios/Classes/Messages.g.swift',
    // iOS and macOS: swiftOut also takes a list of paths.
  ),
)
```

### Data classes

Replace `Map<String, Object?>` arguments with typed classes:

```dart
class SearchRequest {
  final String query;
  final int maxResults;
  SearchRequest({required this.query, required this.maxResults});
}

class SearchReply {
  final List<String> results;
  final bool hasMore;
  SearchReply({required this.results, required this.hasMore});
}
```

### HostApi: Flutter calls native

One method per existing `invokeMethod` call:

```dart
@HostApi()
abstract class MyPluginApi {
  String getPlatformVersion();

  // Async: a `suspend` function in Kotlin, an `async` method in Swift,
  // and a callback in Java, Objective-C, C++, and GObject.
  // Use @asyncCallback for a callback in Kotlin and Swift too.
  @async
  SearchReply search(SearchRequest request);

  @ObjCSelector('addNumber:toNumber:')
  @SwiftFunction('add(_:to:)')
  int add(int a, int b);
}
```

### FlutterApi: native calls Dart

For native-to-Dart callbacks (not streaming):

```dart
@FlutterApi()
abstract class MyPluginFlutterApi {
  void onEvent(String eventName, Map<String?, Object?> data);
}
```

### EventChannelApi: streaming

```dart
// An empty sealed parent, so Dart can switch over every event type
sealed class PlatformEvent {}

class SuccessEvent extends PlatformEvent {
  SuccessEvent({required this.data});
  String data;
}

class ErrorEvent extends PlatformEvent {
  ErrorEvent({required this.message});
  String message;
}

@EventChannelApi()
abstract class MyEventApi {
  PlatformEvent streamEvents();
}
```

> `@EventChannelApi` and `sealed` parents work only with the Swift, Kotlin, and
> Dart generators (Pigeon 30). Keep event channels for other platforms on a
> hand-written `EventChannel`.

## Step 4: Generate code

```bash
dart run pigeon --input pigeons/messages.dart
```

Re-run after every definition change. Commit the generated files, and keep
generated types out of the plugin's public API: generated code changes between
Pigeon versions, so exposing it breaks users on a Pigeon upgrade.

## Step 5: Implement the native side

For each platform the plugin supports, follow its section in
[reference.md](reference.md) (Kotlin, Java, Swift, Objective-C, C++, GObject):

- Implement the generated HostApi interface.
- Register it with the generated `setUp` where `setMethodCallHandler` was
  (Swift puts it on `<Api>Setup`), and pass `null` on detach to unregister.
- Call Dart through the generated FlutterApi class, and stream through the
  generated `<Method>StreamHandler`.

## Step 6: Update the Dart side

```dart
// Before
final result = await _channel.invokeMethod<String>('getPlatformVersion');

// After
final _api = MyPluginApi();
final result = await _api.getPlatformVersion();
```

Implement and register a FlutterApi, if used:

```dart
class MyFlutterApiHandler implements MyPluginFlutterApi {
  @override
  void onEvent(String eventName, Map<String?, Object?> data) {
    // handle the native push
  }
}

MyPluginFlutterApi.setUp(MyFlutterApiHandler()); // usually in plugin init
```

Pigeon generates a top-level stream function named after the method:

```dart
streamEvents().listen((event) {
  switch (event) {
    case SuccessEvent(:final data):
      _onData(data);
    case ErrorEvent(:final message):
      _onError(message);
  }
});
```

## Step 7: Delete old channel code

Remove `MethodChannel`/`EventChannel` declarations, native
`setMethodCallHandler` blocks, `call.method` switches, Map encoding and
decoding, and old channel name constants.

## Federated plugins

Pigeon lives in each **platform implementation package** (`my_plugin_android`,
`my_plugin_ios`, ...), not the app-facing package:

- `pigeons/` and `@ConfigurePigeon` go in the platform package root; run
  pigeon from there (or adjust the `PigeonOptions` output paths).
- `messages.g.dart` goes in that package's `lib/src/`.
- The app-facing and platform interface packages don't use Pigeon. The
  platform interface's abstract class stays hand-written.

## Gotchas

- **Nullable types and enums:** declare them as normal Dart (`String?`, `enum`);
  Pigeon generates native equivalents.
- **Versioning:** Dart and native sides must use generated files from the same
  Pigeon version. Never hand-edit generated files.
- **Multi-instance plugins:** pass a unique `messageChannelSuffix`, e.g.
  `MyPluginApi(messageChannelSuffix: instanceId)` in Dart, and the same suffix
  to native `setUp` (see [reference.md](reference.md)).
- **Threading:** run a method on a background thread with
  `@TaskQueue(type: TaskQueueType.serialBackgroundThread)`.
- **Errors** reach Dart as `PlatformException`. Throw `FlutterError` (Kotlin,
  Java) or `PigeonError` (Swift; `FlutterError` isn't a `Swift.Error`) from
  sync methods and from `@async` in Kotlin and Swift. Callback-style methods
  (`@asyncCallback`, and `@async` in Java, Objective-C, C++, and GObject)
  return the error through the callback.

## Annotation cheatsheet

| Annotation                             | Where                  | What it does                 |
| -------------------------------------- | ---------------------- | ---------------------------- |
| `@ConfigurePigeon(PigeonOptions(...))` | Top of definition file | Sets all output paths        |
| `@HostApi()`                           | Abstract class         | Flutter → Native             |
| `@FlutterApi()`                        | Abstract class         | Native → Flutter             |
| `@EventChannelApi()`                   | Abstract class         | Streaming native → Flutter   |
| `@async`                               | Method                 | `suspend` / `async` native   |
| `@asyncCallback`                       | Method                 | Callback-style native impl   |
| `@ObjCSelector('...')`                 | Method                 | Custom ObjC selector         |
| `@SwiftFunction('...')`                | Method                 | Custom Swift function name   |
| `@TaskQueue(type: ...)`                | Method                 | Threading control            |
| `@SwiftClass()`                        | Data class             | Emit Swift class, not struct |
