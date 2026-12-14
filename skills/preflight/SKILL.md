---
name: preflight
description: >-
  Runs a pre-release check on a Flutter app and reports what would embarrass
  you in the App Store or Play Store: a leaked key, a production build
  pointing at staging, a missing permission string, a version that wasn't
  bumped, a debug-signed release, a placeholder icon, a missing translation.
  Each check reports OK, WARN, or FAIL with a fix. Works with apps from
  `flutter create` and prefers the Very Good CLI layout (flavors, Very Good
  Analysis, 100% coverage). Use when the user is about to cut a release, asks
  "are we ready to ship?", wants a launch or release checklist, or mentions
  preflight for a Flutter app. Don't use for Dart packages, CLIs, or
  non-Flutter projects.
license: MIT
compatibility: >-
  A Flutter app created with `very_good create flutter_app` or
  `flutter create`. Needs Flutter, git, and rg. Very Good CLI is used when
  installed.
allowed-tools: Bash Read Edit
---

# Preflight

Check a Flutter app before a store release and report every problem in one
pass. This adapts [preflight.sh](https://preflight.sh), which only checks web
projects, to mobile apps. Don't install or run the `preflight` CLI.

The checks work for any `flutter create` app and hold apps with the
[Very Good CLI](https://cli.vgv.dev) layout to VGV practices. Other apps get
tips for adopting them at the end of the report.

Read [reference.md](reference.md) for the layout defaults, permission map, network
packages, and secret patterns the checks use.

## Rules

- **Report first.** Run every check, print the report, then offer fixes.
  Don't change files while checking.
- **Fix only what the user approves**, and only the items in
  [Step 5](#step-5-offer-fixes).
- **Never change** signing config, keystores, version numbers, bundle or
  application IDs, or production endpoints and keys. Report them; the user
  decides.
- **Never print a secret.** Report the file, line, and kind of secret only.
- **Use `fvm`.** When the project has `.fvmrc`, run `fvm flutter` and
  `fvm dart`.
- **Check tracked files.** Scan what `git ls-files` lists, so ignored files
  (`key.properties`, local `.env` files) don't raise false alarms. A tracked
  sensitive file is a FAIL.

## Step 1: Scope the run

1. **Detect the layout** ([layouts](reference.md#layouts)):
   - **Very Good CLI:** `lib/main_production.dart` exists and the Android
     build declares `development`, `staging`, and `production` flavors.
   - **Flutter create:** anything else with `lib/main.dart`. If it declares
     its own flavors, ask which flavor and entry point ship to the stores.

   Then set the values every check uses:

   | Value             | Very Good CLI                                     | Flutter create                             |
   | ----------------- | ------------------------------------------------- | ------------------------------------------ |
   | Production target | `lib/main_production.dart`                        | `lib/main.dart`, or the one the user named |
   | Production flavor | `production`                                      | none, or the one the user named            |
   | Build flags       | `--flavor production -t lib/main_production.dart` | none, or `--flavor <name> -t <target>`     |

2. List the platforms: `android/`, `ios/`, `web/`. If `web/` exists, **ask**
   whether this release ships web; skip the web checks unless it does.
3. With nested packages (`packages/`, or `workspace:` in `pubspec.yaml`), run
   the code checks in each.
4. Find the last release: `git describe --tags --abbrev=0`. With no tags, ask
   which commit or version it was.
5. **Ask** whether to run release builds (check 31). They take minutes, and
   iOS needs Xcode.
6. Check for Very Good CLI (`command -v very_good`). Use it where a check
   says so; otherwise use the fallback.

## Step 2: Severity

| Result | Meaning                                                                  |
| ------ | ------------------------------------------------------------------------ |
| `FAIL` | Breaks the release, gets it rejected, or leaks something. Fix first.     |
| `WARN` | Ships, but looks bad or needs a person to decide. Check before shipping. |
| `OK`   | Passed. List it in one line.                                             |
| `SKIP` | Doesn't apply (platform missing, web not shipping). Say why in one line. |

## Step 3: Run the checks

Keep the evidence (`file:line`, command output) for each check.

**Unchanged template files.** A file is the original when
`git log --oneline -- <file> | wc -l` prints `1`. For a `flutter create` app
you can also compare hashes against a fresh `flutter create` in a temporary
folder.

Template defaults (app name, icons, sample code, description, signing) per
layout are in [layouts](reference.md#layouts).

### Code

1. **Analysis.** `flutter analyze`. Any error or warning: FAIL. Infos only:
   WARN. Very Good CLI apps: also FAIL if `analysis_options.yaml` no longer
   includes `package:very_good_analysis`.
2. **Format.** `dart format --output=none --set-exit-if-changed lib test`.
   Changed files: WARN.
3. **Tests and coverage.** Very Good CLI apps:
   `very_good test --recursive --min-coverage 100 --show-uncovered`; under
   100%: WARN, with the uncovered files. Other apps:
   `very_good test --coverage` when installed, else
   `flutter test --coverage`; report coverage without a threshold. No
   `test/`: WARN. Failing tests: FAIL.
4. **Debug leftovers.** Search `lib/` for `print(`, `debugPrint(`,
   `debugger(`, `debugPaintSizeEnabled = true`,
   `showPerformanceOverlay: true`, and `debugShowCheckedModeBanner: true`.
   Any hit: WARN, with `file:line`. `log()` from `dart:developer` is fine.
5. **Leftover TODOs.** `rg -n 'TODO|FIXME|HACK' lib android/app/src ios/Runner`
   plus the Android app build file. Any hit: WARN. Both templates leave TODOs
   in `android/app/build.gradle.kts` that mark unset release settings.
6. **Template leftovers.** WARN for each left in the app: the sample counter,
   the default `README.md`, and the default `description` in `pubspec.yaml`.

### Release identity

7. **Version bump.** Compare `version:` in `pubspec.yaml` with the last
   release. FAIL if the build number (after `+`) didn't increase; stores
   reject a reused one. WARN if the version name didn't change.
8. **Application ID.** FAIL if `applicationId` in the Android app build file
   or `PRODUCT_BUNDLE_IDENTIFIER` in `ios/Runner.xcodeproj/project.pbxproj`
   starts with `com.example`. Very Good CLI apps: FAIL if the production
   flavor has a non-empty `applicationIdSuffix` or the production bundle ID
   ends in `.dev` or `.stg`.
9. **App name.** The name under the icon must be the store name. Very Good
   CLI apps: FAIL if the production `manifestPlaceholders["appName"]`
   (Android) or `FLAVOR_APP_NAME` (iOS) contains `[DEV]` or `[STG]`.
   `flutter create` apps: WARN if `android:label` or `CFBundleDisplayName` is
   still the package name (`my_app`) or its title-cased form (`My App`) and
   the user didn't choose it.
10. **App icons.** Missing icon: FAIL. Unchanged since creation: WARN (still
    the placeholder). Very Good CLI apps check every flavor's icons, and the
    production configurations must set
    `ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon`.
11. **Splash screen.** WARN if `ios/Runner/Base.lproj/LaunchScreen.storyboard`
    and `android/app/src/main/res/drawable*/launch_background.xml` are still
    the originals.

### Signing

12. **Android release signing.** FAIL if `buildTypes.release` uses the
    `debug` `signingConfig` (the `flutter create` default). Report how the
    keystore is provided (`key.properties` or `ANDROID_KEYSTORE_*`
    variables) without reading values.
13. **Signing files in git.** Tracked `*.jks`, `*.keystore`,
    `key.properties`, `*.p12`, `*.p8`, `*.mobileprovision`, or `*.cer`:
    FAIL. WARN if `android/.gitignore` doesn't ignore `key.properties` and
    `*.jks`.
14. **iOS signing.** WARN if the Release configuration (the production one,
    with flavors) has no `DEVELOPMENT_TEAM`. Report `CODE_SIGN_STYLE`; don't
    change it.
15. **Release hardening.** In `android/app/src/main/AndroidManifest.xml`:
    FAIL on `android:debuggable="true"`, WARN on
    `android:usesCleartextTraffic="true"`. Very Good CLI apps: WARN if
    `isMinifyEnabled` is no longer true for release.

### Permissions and platform config

16. **Internet on Android.** Both templates declare `INTERNET` only in the
    `debug` and `profile` manifests. If the app uses the network
    ([network packages](reference.md#network-packages)) and
    `src/main/AndroidManifest.xml` lacks
    `<uses-permission android:name="android.permission.INTERNET"/>`: FAIL.
17. **iOS usage strings.** For each dependency in the
    [permission map](reference.md#permission-map), its
    `NS*UsageDescription` keys must be in `ios/Runner/Info.plist` with a real
    sentence. Missing key: FAIL (the app crashes when it asks). Empty, `TODO`,
    or placeholder text: FAIL (App Review rejects it). A key no dependency
    needs: WARN.
18. **Android permissions.** Same map against `<uses-permission>` in the main
    manifest. Missing: FAIL. Unused, or sensitive (`READ_SMS`,
    `MANAGE_EXTERNAL_STORAGE`, `ACCESS_BACKGROUND_LOCATION`,
    `QUERY_ALL_PACKAGES`): WARN, since Play asks for a justification.
19. **Privacy manifest.** WARN if `ios/Runner/PrivacyInfo.xcprivacy` is
    missing; Apple requires it for required-reason APIs, which many plugins
    use.
20. **iOS locales.** WARN for each locale in the ARB folder (`arb-dir` in
    `l10n.yaml`) missing from `CFBundleLocalizations` in `Info.plist`; iOS
    won't offer it. No `l10n.yaml`: SKIP.

### Production config

21. **Production points at production.** Read the production target and
    every file it pulls config from (`bootstrap.dart`, config or environment
    classes, `--dart-define-from-file` JSON). FAIL on `localhost`,
    `127.0.0.1`, `10.0.2.2`, `ngrok`, or a host or project ID containing
    `dev`, `stg`, `staging`, or `test`. Report the line; don't change it.
22. **Environment keys.** If config is per environment (`.env.*`, `envied`,
    `flutter_dotenv`, `--dart-define-from-file`), list each one's keys. A key
    another environment has and production lacks: FAIL. A tracked file with
    real values: FAIL (check 25).
23. **Firebase per environment.** With Firebase and several environments,
    production needs its own `google-services.json` (Very Good CLI:
    `android/app/src/production/`), `GoogleService-Info.plist`, and
    `firebase_options*.dart`, with a `project_id` that differs from
    development. Missing or shared: FAIL.
24. **Crash reporting is started.** A crash reporter in `pubspec.yaml`
    (`sentry_flutter`, `firebase_crashlytics`, ...) must be started before
    `runApp` (`bootstrap.dart` in Very Good CLI apps), with
    `FlutterError.onError` sending to it: FAIL if never started. No crash
    reporter: WARN.

### Secrets and dependencies

25. **Secrets scan.** Search tracked files with the
    [secret patterns](reference.md#secret-patterns), or
    `gitleaks detect --no-git --redact` when installed. A live secret: FAIL.
    Firebase and Google Maps client keys in platform config are public by
    design: WARN, and remind the user to restrict them in the console.
26. **Lock file.** FAIL if `pubspec.lock` isn't tracked.
27. **Dependency sources.** WARN on `dependency_overrides`, and on `git:` or
    `path:` dependencies outside the repo.
28. **Discontinued packages.** `flutter pub outdated --json`: WARN for each
    one marked discontinued.
29. **Licenses.**
    `very_good packages check licenses --forbidden=GPL-2.0,GPL-3.0,AGPL-3.0,LGPL-2.1,LGPL-3.0`.
    Forbidden license: FAIL. Unreadable: WARN. Without Very Good CLI: SKIP,
    and suggest installing it.
30. **Missing translations.** With `l10n.yaml`:
    `flutter gen-l10n --untranslated-messages-file=build/untranslated.json`;
    untranslated keys: FAIL. Hardcoded user-facing strings in `lib/` outside
    the l10n folder (`Text('`, `Text("`, `title: '`): WARN. No `l10n.yaml`:
    SKIP the first part.

### Release builds (only if the user agreed)

31. **Release builds.** `flutter build appbundle --release <build flags>` and
    `flutter build ios --release --no-codesign <build flags>`. A failed build:
    FAIL, with the first error.

### Web (only if this release ships web)

Missing or template values: WARN.

32. **Page metadata.** `web/index.html` has a real `<title>` (not the package
    name), a non-template `<meta name="description">`, `og:title`,
    `og:description`, `og:image`, and `twitter:card`.
33. **Manifest and icons.** `web/manifest.json` `name`, `short_name`, and
    `description`, `web/favicon.png`, and `web/icons/` aren't template
    defaults.
34. **Hosting.** `<base href="$FLUTTER_BASE_HREF">` is present, and the
    release command sets `--base-href` when the app isn't served from `/`. If
    release builds were approved, also run
    `flutter build web --release -t <production target>`.

## Step 4: Report

Group results by section, FAILs first in each. One line per OK or SKIP;
detail only for WARN and FAIL:

```
✈ Preflight: my_app 1.4.0+23 (last release: v1.3.2, 1.3.2+22)
  Layout: Very Good CLI · flavor: production · target: lib/main_production.dart

RELEASE IDENTITY
  ✗ FAIL  App name
          production FLAVOR_APP_NAME is "[STG] My App" (ios/Runner.xcodeproj/project.pbxproj:512)
          → Set it to "My App" for Debug-, Profile-, and Release-production
  ⚠ WARN  App icons
          AppIcon.icon is unchanged since project creation (Very Good placeholder)
          → Replace ios/Runner/AppIcons/AppIcon.icon with the real icon
  ✓ OK    Version bump

WEB
  – SKIP  Page metadata (web not shipping in this release)

Summary: 1 FAIL, 1 WARN, 28 OK, 4 SKIP. Not ready to ship.
```

End with one verdict: **Not ready to ship** (any FAIL), **Ready, with
warnings to review** (WARNs only), or **Ready to ship**.

### Very Good tips (`flutter create` apps only)

After the verdict, add a short **Very Good tips** section for each of these
the app lacks. They never change the verdict:

- **Flavors:** separate development, staging, and production builds so
  testers never touch production data; `very_good create flutter_app`
  generates them with their own app IDs, names, and icons.
- **Very Good Analysis:** replace `flutter_lints` with `very_good_analysis`.
- **100% coverage:** `very_good test --min-coverage 100` in CI.
- **License checks:** `very_good packages check licenses` in CI.

## Step 5: Offer fixes

List the fixable items by number and ask which to apply. Only these are
fixable:

- Run `dart format lib test`
- Remove `print` and `debugPrint` calls, or swap them for `log()`
- Add the `INTERNET` permission to the main Android manifest
- Add missing locales to `CFBundleLocalizations`
- Add missing keys to `.gitignore`, and untrack files with
  `git rm --cached` (tell the user to rotate any committed secret;
  untracking doesn't remove it from history)
- Add missing translation keys, with text from the user. Never invent
  translations.
- Replace template text (`pubspec.yaml` description, web title, meta tags,
  manifest fields) with text from the user

For everything else, give the exact change and leave it to the user.

After applying fixes, rerun the checks for the fixed items and print their
new results.
