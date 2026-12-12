# Swift Package Manager Migration — Reference

## Package conventions

- `FlutterFramework` is at `../FlutterFramework` relative to `Package.swift` for `ios/plugin_name/`, `macos/plugin_name/`, and `darwin/plugin_name/` alike. Flutter generates it next to the plugin's SPM package folder at build time.
- Library names use hyphens where the package name uses underscores, or the product fails to resolve:

  ```swift
  .library(name: "plugin-name", targets: ["plugin_name"])
  ```

- Never commit `.build/` or `.swiftpm/`.

## Objective-C: public headers

Public headers live under `include/plugin_name/` in the sources directory. SPM uses that directory as the module's include path, so `cSettings` must match: `.headerSearchPath("include/plugin_name")`. Import in `.m` files with `#import "include/plugin_name/PublicHeader.h"`.

## Objective-C: CocoaPods modulemap

If CocoaPods generated a modulemap, exclude it from the SPM target:

```swift
.target(
    name: "plugin_name",
    exclude: [
        "include/cocoapods_plugin_name.modulemap",
        "include/plugin_name-umbrella.h",
    ],
    ...
)
```

For test backward compatibility:

```objc
#if __has_include(<plugin_name/plugin_name-umbrella.h>)
  @import plugin_name.Test;
#endif
```

## Unit tests

If the plugin has XCTests:

1. Remove CocoaPods test dependencies from the `Podfile`.
2. Run `pod install`.
3. Open `example/ios/Runner.xcworkspace` in Xcode.
4. Go to **Package Dependencies** and click **+** to add test-only packages (e.g., OCMock).
5. Ensure the packages are added to the `RunnerTests` target.
6. If the plugin uses `.dynamic` linking, add the plugin to **RunnerTests > Link Binary With Libraries**.
7. Run **Product > Test**.

## Common errors

### `requires minimum platform version X.Y`

See "Minimum OS version errors" in [SKILL.md](SKILL.md).

### `no such module 'FlutterFramework'`

Flutter generates `FlutterFramework` into the ephemeral directory during `flutter build` or `flutter run`. Don't open the package in Xcode before a Flutter build.

### Adding plugin as a local package fails

When adding the plugin package locally in Xcode (right-click **Flutter > Add Files to "Runner"**), Xcode may store an absolute path. Change the entry in `project.pbxproj` to a relative path:

```
path = ../../ios/plugin_name; sourceTree = "<group>";
```

### CocoaPods lint fails after migration

The podspec `source_files` must match the new layout (`'plugin_name/Sources/plugin_name/**/*.{h,m,swift}'`). Lint with the `pod lib lint` command in the SKILL.md verification.

### `Bundle.module` crashes at runtime

`Bundle.module` exists only when SPM builds the target **and** resources are declared in `Package.swift`. Guard every call with `#if SWIFT_PACKAGE`. Resources missing from `resources:` aren't embedded: `Bundle.module` still compiles but fails at runtime.

## Official documentation

- App developers: https://docs.flutter.dev/packages-and-plugins/swift-package-manager/for-app-developers
- Plugin authors: https://docs.flutter.dev/packages-and-plugins/swift-package-manager/for-plugin-authors
