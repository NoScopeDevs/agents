---
name: no-comment
description: >-
  Deletes the comments of a repository, or of one path in it, in any language.
  Reads every comment with its code and sorts it as a tautology, stale, an
  excuse, a guard, or a decision record, then stops for review: tautologies and
  stale comments are deleted, an excuse becomes an issue, a guard stays next to
  its code, and a decision record moves into an ADR or the docs before it is
  deleted. A comment also stays when a lint the repository enables requires
  it, such as public_member_api_docs or document_ignores. Use it whenever asked
  to delete, clean up, audit, or explain the comments of a file, folder, or
  repository, or to make code speak for itself, even if the word "comment" is
  not used.
license: MIT
compatibility: Needs rg. Filing issues needs gh and a GitHub remote.
---

# No comment

Delete comments without losing what they knew. A script can find them, but only reading each one with its code tells what it is worth.

The scope is the path the user gave, or the whole repository. Work from the repository root. When asked only to audit or explain the comments, do steps 1 to 3 and stop at the report of step 3.

## 1. Learn the rules of the repository

Read `AGENTS.md`, `CLAUDE.md`, `CONTRIBUTING.md`, and the README first: they can say where comments are wanted, and they name the formatter, analyzer, and test commands for step 5. Run the analyzer once now and save its warnings, so existing ones are not blamed on the cleanup.

Then find every lint that requires a comment. Most require doc comments (`///` and `/** */` in Dart, Swift, Kotlin, and Rust, JSDoc in JavaScript and TypeScript, a Python docstring, a Go comment on an exported name).

| Language              | Lint that requires a comment                     | Where it is turned on                                         |
| --------------------- | ------------------------------------------------ | ------------------------------------------------------------- |
| Dart                  | `public_member_api_docs` (doc comments)          | `analysis_options.yaml` and every file its `include:` reaches |
| Dart                  | `document_ignores` (a reason above `// ignore:`) | `analysis_options.yaml` and every file its `include:` reaches |
| JavaScript/TypeScript | `jsdoc/require-jsdoc` (doc comments)             | the ESLint config                                             |
| JavaScript/TypeScript | `eslint-comments/require-description` (a reason) | the ESLint config                                             |
| Python                | Ruff or pydocstyle `D1` rules (`D100` to `D107`) | `pyproject.toml`, `ruff.toml`, `setup.cfg`                    |
| Rust                  | `missing_docs`                                   | `#![deny(missing_docs)]`/`warn`, `Cargo.toml` `[lints]`       |
| Go                    | revive `exported`                                | `.golangci.yml`, `revive.toml`                                |
| Swift                 | SwiftLint `missing_docs`                         | `.swiftlint.yml`                                              |
| Kotlin                | detekt `UndocumentedPublic*`                     | `detekt.yml`                                                  |

Follow includes (such as `package:very_good_analysis`) unless the local config turns the lint off. When unsure, delete one such comment, run the analyzer, and put it back: a new warning settles it. With no doc lint on, doc comments are ordinary comments.

Only the doc comments the lint requires are protected. One on a private member, or a `///` inside a function body, is sorted in step 3 like any other comment. Keep the library doc of a package's entry point (`lib/<package>.dart` in Dart, `//!` in a Rust `lib.rs`).

Finally, look for an existing comment check: a script with a `baseline.json` built from [references/ci-check.md](references/ci-check.md), usually under `tool/no_comment/` or `scripts/no_comment/` and named in `AGENTS.md`. If there is one, it is the list for step 2 and the gate for step 5.

## 2. Find the comments

With a comment check, run it with `--list [path]` (comment lines per file, already without strings, directives, and generated files). Otherwise search with `rg`, adjusting the patterns to the languages in scope:

```sh
rg -n --no-heading -e '^\s*(//|#|/\*|\*|--|<!--)' [path]
rg -n --no-heading -e '\S\s+(//|#)\s' [path]
```

The first finds comment lines, the second trailing comments. Both also match strings and URLs, so confirm each hit. Read every comment with the code around it. A block of consecutive comment lines is one comment.

Leave these alone, and do not count them:

- Directives a tool reads: `// ignore:`, `# noqa`, `# type: ignore`, `eslint-disable`, `// @ts-expect-error`, `# shellcheck disable=`, `// swiftlint:disable`, `#[allow(...)]`, `//go:build`, `# frozen_string_literal`, `// coverage:ignore-`, `// dart format off`, release-please markers (`x-release-please-version`, `x-release-please-start-version` … `x-release-please-end`, and the `major`, `minor`, and `patch` forms, often trailing as in `version: 0.1.0 # x-release-please-version`), encoding lines, and shebangs. Match each exactly, colon included: `// ignore the cache` is prose.
- License headers the repository puts on every file.
- Generated files: names such as `*.g.dart`, `*.freezed.dart`, `*.pb.go`, `*_pb2.py`, or a header such as `GENERATED CODE - DO NOT MODIFY`.
- Text that is the content, not a note about it: Markdown, config templates whose comments document options for users, and fixtures a test reads.

## 3. Sort each one

Give every comment exactly one category:

| Category        | It is one when                                                                                                                                                                            | What to do                        |
| --------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | --------------------------------- |
| Tautology       | It repeats what the code under it already says: a name, a type, a step.                                                                                                                   | Delete it.                        |
| Stale           | It talks about code, behavior, or a name that is no longer there. Check it against the current code, not only `git log -L`.                                                               | Delete it.                        |
| Excuse          | It explains why a shortcut is fine: a skipped test, an ignored lint, a swallowed error, a known bug, a `TODO`, a "for now".                                                               | Delete it and draft an issue.     |
| Guard           | It explains why the code next to it must stay as it is, and a reader of the code alone would likely change it by mistake: a sticky flag, an order that matters, a catch that stays broad. | Keep it, shortened to the reason. |
| Decision record | It explains a choice that spans files or modules, or the history behind it.                                                                                                               | Record it, then delete it.        |

Tautology or guard: would a reader of the code alone undo the choice by accident? If so, it is a guard. Guard or decision record: is the reason about this code or a choice beyond it?

In tests, put a comment's point into the test name where you can. A comment that explains why the setup is built a certain way (a timing, a runner type, a fixture's shape) is a guard.

A comment above a directive such as `// ignore:` is an excuse, unless the repository keeps a list of accepted suppressions that includes that directive. When a lint requires it (step 1), keep it and still draft the issue.

Then stop before changing anything. Give the report in your reply, not in a file (not even a plan):

- The count per category, and a list per category with file, line, and the comment's first words.
- Every guard and decision record called out, with where each record would go.
- Each excuse issue as a draft: title, the files, and the body described in step 4.
- When the scope holds several packages or top-level folders, a proposal to land one commit or pull request per package or folder.

End the report with a question (use the agent's question tool if it has one) and wait for the answer before step 4. Ask:

- Which items to delete, and which to keep or move to another category.
- Whether to file the excuse issues on GitHub, or only list them.
- Whether to write the decision records where the report proposes.
- Whether to open a pull request, and whether to split it per package or folder.

Each happens only on a yes. An unanswered item is a no, so ask again rather than guess.

## 4. Act

Do only what the user said yes to.

- **Delete** the comment lines. With many doc comments, delete them together, run the analyzer, and restore the ones it flags. Remove the blank line left between two members and anything that only held the comment (an empty block, a bare `library;`). If an empty-block lint trips, in Dart rename the parameter to `catch (_)` for `empty_catches`.
- **Rename instead** when a comment only describes what the code does (a unit, a number, a rule): put it in the variable, function, or test name, then delete the comment.
- **Guard**: cut it to the reason the code must stay as it is. Drop the history and the restated code.
- **Excuse**: on a GitHub remote, look for an open issue about the same shortcut first (`gh issue list --state open --search "<words>"`). One issue per excuse, covering all its copies: quote the comment, name the files, say why the shortcut is a problem and what done looks like. File only on a yes; otherwise, or without a GitHub remote, list each excuse in the report. Do not fix the shortcut here.
- **Decision record**: if the user said no to writing it, keep the comment and list it in the report. Otherwise put it in the first of these places that fits:
  1. An ADR folder (`doc/adr/`, `docs/adr/`, `docs/decisions/`, `adr/`). Add a bullet with the choice and its reason to the ADR about the same subject, or write a new one with the next number in the format of the others.
  2. `AGENTS.md` or the README of the package, when the comment says how the code works rather than why a choice was made, or what they already say covers it.
  3. A new `adr/0001-<subject>.md` in the docs folder the repository already has (`doc/` or `docs/`), or in `docs/` when there is none. Keep it short: context, decision, consequences.

  Keep the words of the comment where they are accurate, and correct them where the code says otherwise.

## 5. Verify

Regenerate files that embed edited source, such as Mason bundles. Then run the repository's commands from step 1: the formatter on changed files, the analyzer (compare with the saved warnings), and the tests of every changed package. Rerun the step 2 searches: only guards, comments a lint requires, and the exceptions should remain.

With a comment check, run `--update [path]` to lower the baseline, then run it with no arguments: it must pass. A failure in `--update` means a comment was added and has to go.

Deleting a comment must not change behavior or a test result. If the analyzer reports a missing comment, restore the comments it asks for.

## 6. Report

Say how many comments went into each category, link the issues filed and the ADRs or docs that changed, list any excuses left unfiled, and say how many comments are left in scope and why each kind stayed.

Commit as `refactor: delete the comments of <scope>` (it releases nothing), one commit per package or folder if the user approved splitting. Open a pull request (one per package or folder when split) only on a yes; otherwise leave the commits on the branch and say so.

## 7. Enforce it in CI (optional)

When the repository has no comment check, ask whether to add one. Never add it unasked; skip this step on a no.

On a yes, follow [references/ci-check.md](references/ci-check.md) exactly (script, baseline, tests, CI job, ADR, rollout). Do not change its behavior; only fill in what it leaves to the repository (paths, languages, exclusions, directives, CI style). It lands as its own commit, `ci: fail on new comments`, after the cleanup commit.
