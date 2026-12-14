---
name: dart-package-scout
description: >-
  Checks a Dart or Flutter plan or change for code the SDK or a vetted
  package already provides, and reports "for X, use package:Y" with a
  snippet, pros and cons, and an include or skip recommendation, adding
  nothing until the user says yes. Covers dart:collection, dart:async,
  collection, async, stream_transform, quiver, dart-neats (retry,
  sanitize_html), the dart.dev, tools.dart.dev, and google.dev packages,
  and Flutter Favorites, defaulting to the Very Good Ventures pick where
  packages compete without pushing a project off one it uses. Also adds a
  one-line rule to AGENTS.md or CLAUDE.md. Use it between planning and
  building a Dart or Flutter feature, before writing a helper, cache, retry
  loop, debounce, parser, or data structure, when reviewing a Dart diff for
  hand-rolled code, and whenever the user asks if a package exists for
  something, which package to use, or how to avoid reinventing the wheel.
license: MIT
compatibility: >-
  Dart or Flutter project with a pubspec.yaml. Uses the Dart MCP server's
  `pub` and `pub_dev_search` tools when available, and `dart pub` or
  `flutter pub` otherwise. Needs rg.
---

# Dart package scout

Find the parts of a plan or change that the SDK or a vetted package already covers, and report them with enough detail to decide without opening pub.dev. The skill only advises: it changes no code and adds no dependency until the user says yes.

Two jobs, in order: **setup** (the project's memory file has the one-line rule) and **check** (report each part a package covers).

## 1. Setup

Look for the rule in `AGENTS.md`, `CLAUDE.md`, `GEMINI.md`, `.github/copilot-instructions.md`, and `.cursor/rules/`. Search for the skill's name first, then read the files for a rule that says the same thing in other words.

```sh
rg -il 'dart-package-scout|vetted package|reinvent' AGENTS.md CLAUDE.md GEMINI.md .github/copilot-instructions.md .cursor/rules 2>/dev/null
```

- **Rule present**: go to the check. A helper the catalog covers, written by hand after the rule was added, is a finding like any other.
- **Rule missing**: propose adding it and wait for a yes. Use `AGENTS.md` when it exists, `CLAUDE.md` when it's the only one, and only one of them when `CLAUDE.md` imports `AGENTS.md` (`@AGENTS.md`). With no memory file, offer to create `AGENTS.md`. Put the rule under an existing dependencies or code style section when there is one. Ask in the same message as the report.

The rule:

```markdown
- Before writing a helper, check whether the Dart SDK, a package already in `pubspec.yaml`, or a vetted package (dart.dev, tools.dart.dev, google.dev, Flutter Favorites) already does it. Propose it with a snippet, its pros and cons, and a recommendation, and ask before adding it. The `dart-package-scout` skill has the catalog.
```

## 2. Check

### Learn the project

Read `pubspec.yaml` (of the package the change touches, in a workspace) and `pubspec.lock` when it exists. Note:

- Flutter app, Flutter package, or pure Dart package. Pure Dart can't use a package that depends on Flutter.
- Published or not (no `publish_to: none`). A published package passes every dependency to its users.
- The SDK constraint. A package version needing a newer SDK is a con.
- Direct dependencies, and packages already in `pubspec.lock`.
- Packages that compete with a catalog pick (`riverpod`, `provider`, `get_it`, `mockito`, `auto_route`, `freezed`, ...).

### Find what a package covers

The input is a **plan** (list each step that writes logic of its own) or a **change** (`git diff` against the base branch, or the files the user names; read the added code).

Match each item against the catalog, reading only the matching section:

1. [references/dart.md](references/dart.md): the Dart SDK, dart.dev, tools.dart.dev, and google.dev packages, dart-neats, and quiver. Its "Signs in code" table maps hand-written patterns to replacements.
2. [references/flutter.md](references/flutter.md), for Flutter projects only: Flutter SDK, Very Good Ventures picks, Flutter Favorites, and "Competing packages".

When the catalog has nothing for a generic need (a date parser, a color library, a QR code), search pub.dev with `pub_dev_search` or `https://pub.dev/api/search?q=<query>`. Offer a result, marked **unvetted**, only when it has:

- a verified publisher
- at least 140 of 160 pub points (`https://pub.dev/api/packages/<name>/score`)
- a release in the last 12 months, and isn't discontinued
- support for the project's platforms and SDK constraint

Skip the project's own domain logic. The skill is for generic problems.

### Decide

Prefer, in order:

1. **The Dart or Flutter SDK.**
2. **A direct dependency** of the project.
3. **A package already in `pubspec.lock`.** It must still be added as a direct dependency before the code imports it, or `depend_on_referenced_packages` fails.
4. **A new catalog package**: dart.dev, tools.dart.dev, and google.dev over Flutter Favorites, Flutter Favorites over other publishers.
5. **An unvetted pub.dev result.**

Recommend **include** for code that is easy to get wrong (concurrency, retries, time, caching, cryptography, HTML sanitizing, parsing, cross-platform paths) or that would appear in several places. Recommend **skip** when it saves two or three lines used once, when a published package would pass a heavy dependency to its users for a small gain, or when it competes with a package the project uses.

When the project uses a competitor of a catalog pick, recommend within what it uses and name the conflict. Never propose switching; that's a migration only the user starts.

## Report

Stop before changing anything. Reply in this shape:

````markdown
## Package check: <plan or change name>

### 1. <the need, in the plan's words>

**Use:** `package:retry`: `retry()` with exponential backoff (google.dev, new dependency)

```dart
// Instead of a hand-written loop with Future.delayed:
final response = await retry(
  () => client.get(uri).timeout(const Duration(seconds: 5)),
  retryIf: (e) => e is SocketException || e is TimeoutException,
  maxAttempts: 3,
);
```

**Pros:** Backoff with jitter, tested, about 200 lines with no dependencies of its own.
**Cons:** One new dependency for one call site.
**Recommendation:** Include. Retry loops tend to have bugs, such as retrying non-transient errors or missing jitter.

### 2. ...

### Summary

| # | Need             | Package      | Status    | Recommendation |
| - | ---------------- | ------------ | --------- | -------------- |
| 1 | Retry on failure | `retry`      | new       | Include        |
| 2 | Group by status  | `collection` | in lock   | Include        |
| 3 | Pad a string     | `dart:core`  | SDK       | Include        |
| 4 | Debounce search  | `rxdart`     | conflicts | Skip           |
````

Write each snippet (under 15 lines) in the project's own names, types, and call site from the plan or diff, not a README example.

End with one question, using the agent's question tool when it has one: which findings to apply, and, if the rule is missing, whether to add it and to which file. Anything unanswered counts as a no.

## Apply

Only for approved findings:

1. Add new dependencies with the Dart MCP server's `pub` tool, `command: add`, all in one call through `packageNames`, with `dev:` in front of test-only ones (`dev:mocktail`, `dev:fake_async`). Without the MCP server, run `dart pub add` or `flutter pub add`, through `fvm` when the project has a `.fvmrc`. Let pub pick the version.
2. Add the rule line to the memory file the user picked.
3. Build or change the code with the approved packages. Skipped findings stay hand-written and get no second proposal.
4. Run the analyzer and the tests of the changed package.

Report the packages added, with the versions pub picked, and the files that changed.
