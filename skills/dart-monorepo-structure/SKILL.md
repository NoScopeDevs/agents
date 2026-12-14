---
name: dart-monorepo-structure
description: >-
  Audits the folder layout of a Dart or Flutter monorepo and suggests changes,
  one optional suggestion at a time: packages/ for shared code and apps/ for
  deployables, reusable code stuck inside an app, packages that are really
  apps, subgroups for a large packages/ folder, Pub Workspace adoption, shared
  dependency versions, and packages left out of the workspace. Each suggestion
  comes with a before and after tree, pubspec snippets, and pros and cons, and
  nothing moves until the user approves it. Use when asked to review,
  organize, restructure, or clean up a Dart or Flutter repo with several
  packages, when asked where a package or app should live, whether to adopt
  Pub Workspaces or move off Melos-only setups, when a root AGENTS.md or
  CLAUDE.md has grown package-specific rules, or when a single-app repo is
  about to get a second package. Don't use for non-Dart monorepos or to create
  a monorepo from scratch.
license: MIT
compatibility: >-
  A git repository with Dart or Flutter packages. Needs git, dart (or flutter),
  and rg; uses fvm when the repo has a .fvmrc.
allowed-tools: Bash Read Edit Write
---

# Dart monorepo structure

Read [reference.md](references/reference.md) for the role signals, layout
trees, workspace snippets, and the list of places a move has to update.

## Rules

- **Suggest, don't judge.** A different layout is not a failure. Every change
  is a separate, optional suggestion the user can turn down.
- **Report first.** Run Steps 1 to 6 without changing a file, then report and
  stop (Step 7).
- **Nothing changes without a yes.** Apply only approved suggestions. An
  unanswered suggestion counts as a no.
- **Keep the tooling working.** After every applied change, `dart pub get` and
  `dart analyze` pass with the repo's own tooling (Pub Workspace, Melos, or
  per-package `pub get`). Don't switch tooling as part of a move.
- **Use the repo's SDK.** `fvm dart` and `fvm flutter` when the repo has a
  `.fvmrc`; `flutter pub get` for packages that depend on Flutter.
- **Out of scope:** enforcing which package may depend on which, non-Dart
  packages (mention them, don't move them), and creating a monorepo from
  scratch.

## Step 1: Find the current setup

Read `AGENTS.md`, `CLAUDE.md`, `CONTRIBUTING.md`, the README, and
`.github/workflows/` first: they often say why a folder is where it is.

1. **Tooling.**
   - Pub Workspace: root `pubspec.yaml` has a `workspace:` list, members set
     `resolution: workspace`.
   - Melos: a `melos.yaml`, or a `melos:` key in the root `pubspec.yaml`
     (Melos 7). Note its `packages:` globs and `scripts:`.
   - Neither: every package runs its own `pub get`.
   - The lowest Dart SDK constraint across packages, and the `.fvmrc` version.
2. **Packages.** List every tracked `pubspec.yaml`:

   ```sh
   git ls-files '*pubspec.yaml' | rg -v '(^|/)(\.dart_tool|build|ephemeral)/'
   ```

   Record how the root includes each: explicit path in `workspace:`, a glob
   (`workspace:` or Melos `packages:`), or not at all.
3. **Dependents.** For each package, list the packages that depend on it
   (`path:` dependencies, and by name inside a workspace). Read
   `dependencies` and `dev_dependencies` separately: a package used only as a
   dev dependency (lint or test helper) is still shared.
4. **Roles.** Give each package one role from the
   [role table](references/reference.md#roles). When signals disagree, say so
   and pick the role its dependents imply.
5. **Memory files.** List the instructions agents load:

   ```sh
   git ls-files | rg '(^|/)(AGENTS|CLAUDE|GEMINI)\.md$|copilot-instructions\.md$|\.cursor/rules/'
   ```

   Note where each lives, how `CLAUDE.md` relates to `AGENTS.md` (symlink,
   `@AGENTS.md` import, or copy), and which sections of a root or app file
   are about one package only.

Write a short profile: tooling, SDK range, members, memory files, and a table
of package, path, role, dependents, and workspace status.

## Step 2: Suggest a layout

Pick the target layout from the roles, not the current folder names:

- `packages/`: code other packages depend on, and anything published to
  pub.dev. A published CLI is a package.
- `apps/`: deployables (Flutter apps, servers, internal tools that ship). Split
  out `clis/` or `sites/` only when there are several.
- A library-only repo gets no `apps/`; packages stay at the root or in
  `packages/`.
- Never "misplaced": `examples/` or a package's `example/`, lint and config
  packages, `tests/` or `e2e/`, `templates/` or `bricks/`, `tools/` or
  `tool/`.

Keep the repo's names when they mean the same thing (`app/` for a single app,
`pkgs/`, `libs/`). Suggest a rename only when the names hide the published
versus deployed split.

A single-app repo with no other packages needs no change. Say so, and say what
to do when the second package arrives.

## Step 3: Find misplaced code

- **Shared code inside an app.** A package nested in an app folder
  (`apps/<app>/packages/<name>`) that a second package or app depends on.
  Suggest moving it to `packages/`.
- **App-only code inside an app.** A nested package only its own app uses
  stays until a second user appears.
- **A package that is really an app.** Something in `packages/` with
  `publish_to: none`, a `main.dart` with platform folders or a server
  entrypoint, and no dependents. Suggest moving it to `apps/`.

Flag reusable code that isn't a package only when another package already
copies it. Name the files and the copy; don't hunt for every helper.

## Step 4: Suggest subgroups

Once `packages/` holds about a dozen packages, or names share a prefix,
suggest the grouping the names already imply (don't invent layers):

- **Plugin families:** `packages/<plugin>/<plugin>`,
  `<plugin>_platform_interface`, `<plugin>_web`, ...
- **Layers:** `packages/core/` and `packages/feature/`.

## Step 5: Scope the memory files

Agents load the memory file of every folder they work in, from the root down,
so one package's rules in the root reach every agent and get left behind when
the package moves. Suggest:

- **The root keeps what holds everywhere:** layout, tooling and its commands,
  repo-wide conventions, and a short list of packages with their own file.
- **Each package gets its own file** for what only it needs (commands,
  flavors, release steps, generated code, quirks): move those sections from
  the root (or the app's file) into `<package>/AGENTS.md`, and link the root to
  it.
- **Pair it the way the repo already does.** If the root `CLAUDE.md` is a
  symlink to or imports `AGENTS.md`, do the same per package. Without a
  pattern, use `AGENTS.md` plus a `CLAUDE.md` holding `@AGENTS.md`.

Move text, don't rewrite it. Leave a package without a file when the root says
nothing specific about it. In the report, show a before and after outline of
each file ([example](references/reference.md#memory-files)).

## Step 6: Optional tooling suggestions

Offer each on its own, skipping the ones that already hold:

1. **Pub Workspace adoption.** Skip it, and say why, when something blocks it:
   - a package's SDK constraint is below Dart 3.6, and raising it isn't the
     user's call here
   - members' SDK constraints can't share one resolution
   - an app builds with Flutter flavors (`--flavor`)
   - Melos scripts would need rewriting

   Otherwise show the root `workspace:` list and each member's
   `resolution: workspace` line ([snippets](references/reference.md#pub-workspace)).
2. **Shared dependency versions.** When two or more packages constrain the same
   dependency differently, suggest one place for the version: Melos
   `bootstrap` `dependencies` when the repo uses Melos, otherwise one
   constraint in each member, kept in sync by the workspace's single
   resolution.
3. **Notes for packages left out.** For each package the workspace or Melos
   globs don't include, suggest a line saying why, in the root README or a
   file such as `tool/non_workspace_packages.md`. If it was left out by
   accident, suggest adding it instead.

## Step 7: Report and stop

Report in your reply, in this order:

1. **Current setup:** the Step 1 profile.
2. **Suggestions**, numbered, each with:
   - what changes and why, in one or two sentences
   - a before and after tree of only the folders that change
   - the pubspec snippets that change (`workspace:`, `path:` dependencies,
     `resolution:`)
   - pros and cons, and the files that also change (CI, imports, docs,
     memory files)
3. **Left as is:** places that look odd but stay, with the reason.

End by asking (with the agent's question tool if it has one) which
suggestions to apply, and in what order. Stop there.

## Step 8: Apply, one suggestion at a time

For each approved suggestion, in the user's order:

1. Check the tree is clean (`git status --porcelain`), so each suggestion is
   its own commit.
2. Move folders with `git mv`.
3. Update every item in the
   [checklist](references/reference.md#what-a-move-touches); find them with
   `rg -F '<old/path>'`. A package's own memory file moves with it; when its
   rules still sit in the root or the app's file, move them into the package.
4. Verify with the repo's tooling: `dart pub get` (or `flutter pub get`, or
   `melos bootstrap`) and `dart analyze` in every touched package, then their
   tests.
5. Commit, for example `refactor: move date_utils to packages/`.

If a check fails and the fix isn't a path the move missed, revert the
suggestion (`git reset --hard` to the commit before it, after asking) and
report why.

When done, list the commits, the checks that passed, and anything left for the
user, such as a pub.dev `repository:` URL or a branch protection rule naming
an old path.
