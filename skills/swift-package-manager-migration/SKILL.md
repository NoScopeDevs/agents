---
name: swift-package-manager-migration
description: >-
  Step-by-step guide for migrating Flutter apps and plugins from CocoaPods to
  Swift Package Manager. Use when enabling Swift Package Manager support in a
  Flutter app, migrating a Flutter plugin to add Swift Package Manager support
  alongside CocoaPods, updating Package.swift, or troubleshooting SPM
  integration issues.
license: MIT
compatibility: Flutter apps and plugins targeting iOS or macOS.
---

# Swift Package Manager Migration

Pick the path:

- **App developer**: owns a Flutter app and wants its iOS/macOS build off CocoaPods. One command; Flutter migrates the project.
- **Plugin author**: maintains a Flutter plugin and wants SPM support without dropping CocoaPods. Restructure sources and add a `Package.swift`.

Common errors, naming and header conventions, and official docs are in [reference.md](reference.md).

---

## Path 1: App developers

### Prerequisites

- Flutter 3.24 or higher (`flutter --version`). SPM is off by default.
- Plugins that don't support SPM yet fall back to CocoaPods.

### Enable and migrate

```sh
flutter config --enable-swift-package-manager
flutter run          # iOS
flutter run -d macos # macOS
```

On first run Flutter prints `Adding Swift Package Manager integration...` and modifies `ios/Runner.xcodeproj/project.pbxproj` and `ios/Runner.xcodeproj/xcshareddata/xcschemes/Runner.xcscheme`.

### Manual migration (if automatic fails)

A failed automatic migration is a Flutter bug. Before changing anything, save the error output and copies of `ios/Runner.xcodeproj/project.pbxproj` and `ios/Runner.xcodeproj/xcshareddata/xcschemes/Runner.xcscheme`, and tell the user they can report it at https://github.com/flutter/flutter/issues/new?template=2_bug.yml with those files. Don't file the issue yourself: it is public, and the project files can name private targets and paths.

1. **Add FlutterGeneratedPluginSwiftPackage.** Open `ios/Runner.xcworkspace` in Xcode, select the project, go to **Package Dependencies**, click **+** > **Add Local...**, and add `ios/Flutter/ephemeral/Packages/FlutterGeneratedPluginSwiftPackage`. Confirm it's listed in **Frameworks, Libraries, and Embedded Content** for the `Runner` target.
2. **Add the pre-action script**, for each scheme/flavor: **Product > Scheme > Edit Scheme**, expand **Build** > **Pre-actions**, click **+** > **New Run Script Action**, set **Provide build settings from** to `Runner`, and paste:

   ```sh
   "$FLUTTER_ROOT/packages/flutter_tools/bin/xcode_backend.sh" prepare
   ```

3. **Verify** with `flutter run`: **Run Prepare Flutter Framework Script** runs as a pre-action and `FlutterGeneratedPluginSwiftPackage` is a target dependency.

### Minimum OS version errors

For `Target Integrity: The package product 'plugin_name_ios' requires minimum platform version 14.0`, raise **Minimum Deployments** in the Xcode target, then:

```sh
flutter build ios --config-only      # iOS
flutter build macos --config-only    # macOS
```

### Opt out or remove

- One project, in `pubspec.yaml` (takes precedence over the global flag):

  ```yaml
  flutter:
    config:
      enable-swift-package-manager: false
  ```

- Globally: `flutter config --no-enable-swift-package-manager`
- Remove entirely: run the global opt-out and `flutter clean`, then in Xcode remove `FlutterGeneratedPluginSwiftPackage` from **Package Dependencies** and from **Frameworks, Libraries, and Embedded Content**, and delete **Run Prepare Flutter Framework Script** under **Product > Scheme > Edit Scheme > Build > Pre-actions**.

### Known limitations

- Add-to-app is not supported ([flutter#146957](https://github.com/flutter/flutter/issues/146957)).
- Ruby and CocoaPods are no longer needed once all dependencies support SPM.

---

## Path 2: Plugin authors

Plugins must support **both** SPM and CocoaPods during the transition: keep the `.podspec`.

### Prerequisites

Flutter 3.41.0+, Dart 3.11.0+, Swift 5.9+. In `pubspec.yaml`:

```yaml
environment:
  sdk: ^3.11.0
  flutter: ">=3.41.0"
```

### Directory structure

The platform folder is `ios/`, `macos/`, or `darwin/` (one implementation shared by iOS and macOS). The nested folder name must match the package name in `Package.swift`. Examples below use `ios/`; substitute your platform folder everywhere.

```
plugin_name/
└── ios/                                          # or macos/ or darwin/
    ├── plugin_name/                              # SPM package root
    │   ├── Package.swift
    │   └── Sources/
    │       └── plugin_name/
    │           ├── [Swift or ObjC source files]
    │           ├── include/plugin_name/          # ObjC only
    │           │   ├── .gitkeep
    │           │   └── [public headers (.h)]
    │           └── PrivacyInfo.xcprivacy         # if used
    └── plugin_name.podspec                       # keep for CocoaPods
```

```sh
mkdir -p ios/plugin_name/Sources/plugin_name

# Objective-C only
mkdir -p ios/plugin_name/Sources/plugin_name/include/plugin_name
touch ios/plugin_name/Sources/plugin_name/include/plugin_name/.gitkeep
```

### `Package.swift`

Same file for `ios/`, `macos/`, and `darwin/`; Flutter provides `FlutterFramework` next to the package root.

```swift
// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "plugin_name",
    platforms: [
        .iOS("13.0"),
        .macOS("10.15"),
    ],
    products: [
        // If plugin_name contains underscores, use hyphens in the library name.
        .library(name: "plugin-name", targets: ["plugin_name"]),
    ],
    dependencies: [
        .package(name: "FlutterFramework", path: "../FlutterFramework"),
    ],
    targets: [
        .target(
            name: "plugin_name",
            dependencies: [
                .product(name: "FlutterFramework", package: "FlutterFramework"),
            ],
            resources: [
                // .process("PrivacyInfo.xcprivacy"),
            ]
        ),
    ]
)
```

For Objective-C, add `cSettings: [.headerSearchPath("include/plugin_name")]` to the target after `resources:`.

### Move source files

```sh
# Objective-C: move public headers first
mv ios/Classes/*.h ios/plugin_name/Sources/plugin_name/include/plugin_name/

mv ios/Classes/* ios/plugin_name/Sources/plugin_name/
mv ios/Assets/* ios/plugin_name/Sources/plugin_name/ 2>/dev/null || true
mv ios/Resources/* ios/plugin_name/Sources/plugin_name/ 2>/dev/null || true
```

If the plugin has `PrivacyInfo.xcprivacy`, make sure it landed in `Sources/plugin_name/` and uncomment `.process("PrivacyInfo.xcprivacy")` in `resources:`.

### Objective-C imports

`#import` statements in `.m` files use the path under the headers directory:

```objc
// Before
#import "PublicHeaderFile.h"

// After
#import "include/plugin_name/PublicHeaderFile.h"
```

If CocoaPods generated a modulemap, see "Objective-C: CocoaPods modulemap" in [reference.md](reference.md).

### Bundle loading for resources

```swift
#if SWIFT_PACKAGE
    let url = Bundle.module.url(forResource: "image", withExtension: "jpg")
#else
    let url = Bundle(for: Self.self).url(forResource: "image", withExtension: "jpg")
#endif
```

```objc
#if SWIFT_PACKAGE
    NSBundle *bundle = SWIFTPM_MODULE_BUNDLE;
#else
    NSBundle *bundle = [NSBundle bundleForClass:[self class]];
#endif
NSURL *url = [bundle URLForResource:@"image" withExtension:@"jpg"];
```

### Pigeon output paths (if used)

In `pigeons/messages.dart`:

```dart
// Swift
swiftOut: 'ios/plugin_name/Sources/plugin_name/messages.g.swift',

// Objective-C
objcHeaderOut: 'ios/plugin_name/Sources/plugin_name/include/plugin_name/messages.g.h',
objcSourceOut: 'ios/plugin_name/Sources/plugin_name/messages.g.m',
objcOptions: ObjcOptions(
  headerIncludePath: './include/plugin_name/messages.g.h',
),
```

### CocoaPods `.podspec`

```ruby
# Before
s.source_files = 'Classes/**/*.swift'
s.public_header_files = 'Classes/**/*.h'
s.resource_bundles = {'plugin_name_privacy' => ['Resources/PrivacyInfo.xcprivacy']}

# After
s.source_files = 'plugin_name/Sources/plugin_name/**/*.{h,m,swift}'
s.public_header_files = 'plugin_name/Sources/plugin_name/include/**/*.h'
s.resource_bundles = {'plugin_name_privacy' => ['plugin_name/Sources/plugin_name/PrivacyInfo.xcprivacy']}
```

### `.gitignore`

```gitignore
.build/
.swiftpm/
```

With Objective-C include directories, also add `!.gitkeep`.

### Unit tests

If the plugin has XCTests, see "Unit tests" in [reference.md](reference.md).

---

## Verification

Test both package managers before opening a PR.

```sh
# CocoaPods
flutter config --no-enable-swift-package-manager
cd example/
flutter run
cd ..
pod lib lint ios/plugin_name.podspec --configuration=Debug --skip-tests --use-modular-headers --use-libraries

# Swift Package Manager
flutter config --enable-swift-package-manager
cd example/
flutter run
# Confirm "Package Dependencies" appears in the Xcode Project Navigator
```
