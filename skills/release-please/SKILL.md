---
name: release-please
description: >-
  Step-by-step guide for setting up release-please to automate versioning,
  changelog generation, and GitHub releases in any repository — with a
  dedicated section for Dart/Flutter projects (pub.dev publishing included).
  Use this skill whenever the user asks how to automate releases, set up
  release-please, configure release PRs, automate CHANGELOG generation,
  bump versions automatically, publish to pub.dev on tag, or wire up
  Conventional Commits to a release pipeline. Also use it when the user
  mentions release-please-action, a release-please config or manifest file,
  or wants to understand how release PRs work.
license: MIT
compatibility: Any GitHub-hosted repository. Dart/Flutter section requires pub.dev access.
---

# Release Please Setup

Set up [`release-please`](https://github.com/googleapis/release-please) to
automate versioning, changelogs, and GitHub releases from
[Conventional Commits](https://www.conventionalcommits.org/).

Copy config files and workflows from [reference.md](reference.md).

## Required layout

Every setup uses this layout, for one package or many:

```text
.github/
├── release_please/
│   └── <component>/
│       ├── config.json
│       └── manifest.json
└── workflows/
    └── release.yaml
```

- Each component gets its own folder under `.github/release_please/`
  (underscore, not hyphen) with one `config.json` and one `manifest.json`.
  Name the folder after the component: `app`, `api`, `site`, or the package
  name.
- Never use root files such as `.release-please-config.json` or
  `.release-please-manifest.json`, flat files such as `app-config.json`, or
  one config that lists several components.
- Name the workflow `.github/workflows/release.yaml`, never
  `release-please.yaml`.
- In a monorepo, title every Release PR `chore(<component>): vX.Y.Z`, such
  as `chore(app): v1.2.0`. Set these on the package in each config
  (`${version}` has no `v`, so the pattern adds it):

```json
"component": "app",
"pull-request-title-pattern": "chore(${component}): v${version}",
"component-no-space": true
```

- In a repo with one package, title it `chore: vX.Y.Z` and tag it `vX.Y.Z`.
  Drop `component` and `component-no-space`, and keep the
  `.github/release_please/<name>/` folder:

```json
"include-component-in-tag": false,
"pull-request-title-pattern": "chore: v${version}"
```

`${component}` is empty when `include-component-in-tag` is `false`, so
`chore(${component}): v${version}` gives `chore(): v0.1.0`. With that
setting, write the name into the pattern (`chore(my_package): v${version}`)
or leave the scope out.

## How it works

On each push to the default branch, release-please looks for releasable
commits (`feat`, `fix`, `deps`, or breaking changes) and opens or updates a
**Release PR** with the new `CHANGELOG.md` entry and version bump. Merging it
creates the tag and GitHub Release. Nothing ships until that merge.

| Commit prefix                                     | SemVer bump | Example                               |
| ------------------------------------------------- | ----------- | ------------------------------------- |
| `fix:`                                            | PATCH       | `fix: handle null state in LoginBloc` |
| `feat:`                                           | MINOR       | `feat: add OAuth2 login flow`         |
| `feat!:` / `fix!:` / `BREAKING CHANGE:` in footer | MAJOR       | `feat!: remove deprecated API`        |
| `chore:`, `docs:`, `refactor:`, `test:`, `ci:`    | none        | `chore: bump dependencies`            |

Use squash-merge for all PRs, so the PR title becomes the commit
release-please reads (step 6).

## Setup steps

### 1. Create the workflow

Create `.github/workflows/release.yaml`:

```yaml
name: release

concurrency:
  group: release
  cancel-in-progress: false

on:
  push:
    branches:
      - main

permissions:
  contents: write
  issues: write
  pull-requests: write

jobs:
  release:
    runs-on: ubuntu-latest
    steps:
      - uses: googleapis/release-please-action@v5
        with:
          token: ${{ secrets.RELEASE_PLEASE_TOKEN || secrets.GITHUB_TOKEN }}
          config-file: .github/release_please/app/config.json
          manifest-file: .github/release_please/app/manifest.json
```

Replace `app` with the component name. Add one step per component
([Monorepo](#monorepo)).

**Token:** GitHub starts no workflow from what `GITHUB_TOKEN` creates, so
checks don't run on the Release PR and a tag-triggered workflow (like
`pub_publish.yaml`) never starts. Set the `RELEASE_PLEASE_TOKEN` secret to a
PAT when you need either; pub.dev publishing always does. PAT permissions are
in [reference.md](reference.md#pat-personal-access-token).

### 2. Create the config

Create `.github/release_please/<component>/config.json` from a
[reference template](reference.md#config-file). Key fields:

| Field                | Purpose                                                |
| -------------------- | ------------------------------------------------------ |
| `release-type`       | Strategy: `dart`, `node`, `simple`, etc.               |
| `changelog-path`     | Where to write the changelog (default: `CHANGELOG.md`) |
| `packages`           | The component's path; only one entry per config        |
| `changelog-sections` | Which commit types appear in the changelog             |

### 3. Create the manifest

Create `manifest.json` next to the config. It holds the last released
version of that component only, and release-please updates it after each
release:

```json
{
  ".": "0.1.0"
}
```

For a package that was never released, start with `{}` (step 5).

### 4. Allow Actions to create PRs

In **Settings → Actions → General**, enable "Allow GitHub Actions to create
and approve pull requests". Without it the workflow fails with a permissions
error whatever the token's scopes.

### 5. Bootstrap (first time only)

Without a starting point, the first Release PR lists every old `feat:` and
`fix:` in the history.

- **Already released:** put the last released version in the manifest, and
  set `bootstrap-sha` in the config to the full SHA of the commit **before**
  the first one the next changelog should include.
- **Never released:** leave the package out of the manifest (`{}`) and set
  `"initial-version": "0.1.0"` on the package. A version in the manifest,
  `0.0.0` included, counts as a release, so `initial-version` is then ignored
  and the first release is a bump from it. Add `bootstrap-sha` too when the
  history is long.

```json
{
  "bootstrap-sha": "<full commit sha>",
  "packages": {
    ".": {
      "release-type": "dart",
      "initial-version": "0.1.0"
    }
  }
}
```

Delete `bootstrap-sha` once the first Release PR is merged; it's ignored
after that.

The first release still needs a commit that shows up in the notes: its type
must be in `changelog-sections`. With the template sections, `chore:` works
and `ci:` doesn't.

**Existing `CHANGELOG.md`.** release-please adds each entry above the first
`## x.y.z` (or `### x.y.z`) header. A file without version headers gets the
first entry above its preamble, and its `# Changelog` becomes
`## Changelog`. When restarting at `0.1.0`, delete the old changelog or keep
its version headers. To carry old release notes into the first entry, add
them to the setup PR body before you squash-merge it:

```text
BEGIN_COMMIT_OVERRIDE
feat: add artifact upload
fix: handle missing build number
END_COMMIT_OVERRIDE
```

Each line becomes a commit in the notes, in place of the PR title.

### 6. Check PR titles

release-please silently skips a commit without a Conventional Commits type:
`Update login flow` never reaches a release or the changelog.

- Add the [`semantic_pull_request` workflow](reference.md#pr-title-check) and
  make it a required check in the branch rules.
- In **Settings → General → Pull Requests**, allow only squash merging and
  set its default message to **Pull request title** (otherwise a one-commit
  PR uses the commit title).

## Dart / Flutter projects

`release-type: dart` bumps the version in the `pubspec.yaml` at the package
path and updates `CHANGELOG.md`. It ignores `version-file`.

### Version constants

To bump a version constant too (common in CLIs), add the file to
`extra-files` and mark the line. release-please only changes marked lines:

```json
"extra-files": ["lib/src/version.dart"]
```

```dart
const packageVersion = '0.1.0'; // x-release-please-version
```

For several lines, wrap them in `x-release-please-start-version` and
`x-release-please-end`.

### Flutter apps

When the app lives in `packages/app` of a workspace but its changelog and
tags belong to the repository, use `release-type: simple` with a generic
extra file pointing at the app's `pubspec.yaml`
([template](reference.md#flutter-app-in-a-workspace)),
and mark its version line:

```yaml
version: 0.1.0 # x-release-please-version
```

- Keep `"type": "generic"`. A `.yaml` path given as a plain string gets the
  YAML updater, which rewrites the file and drops its comments, marker
  included.
- The marker replaces the whole version, `+build` included, so leave the
  build number out and pass it at build time
  (`flutter build ipa --build-number=$BUILD_NUMBER`).

### pub.dev publishing

Add [`pub_publish.yaml`](reference.md#pubdev-publish-workflow),
triggered by tags matching `v[0-9]+.[0-9]+.[0-9]+*`. It authenticates with
OIDC (`id-token: write`, no stored credentials) and runs
`dart pub publish --force`. Enable automated publishing for the package on
pub.dev first, and set `RELEASE_PLEASE_TOKEN` before the first release, since
a tag created with `GITHUB_TOKEN` starts no workflow.

## Monorepo

Give each component its own folder, config, and manifest, and one action
step in `release.yaml`. Each gets its own Release PR, changelog, and
`bootstrap-sha`, and a broken config only blocks its own component. Full
examples: [reference.md](reference.md#monorepo).

- Give each a distinct `component`, so titles differ (`chore(app): v1.2.0`,
  `chore(api): v0.3.0`). release-please finds its Release PRs by label and
  title, so two configs with the same title claim each other's PRs.
- Add a label per component: `"label": "autorelease: pending,release: api"`.
- Set `"include-component-in-tag": true` so tags are prefixed (`api-v1.2.0`)
  and don't collide. Only a package published from a plain `v1.2.0` tag
  (like a pub.dev package at the root) keeps it `false`, and its
  `pub_publish.yaml` pattern then matches only that unprefixed tag.
- Run one step per config in the same job:

```yaml
- name: 🏷️ Release Please (api)
  uses: googleapis/release-please-action@v5
  with:
    token: ${{ secrets.RELEASE_PLEASE_TOKEN || secrets.GITHUB_TOKEN }}
    config-file: .github/release_please/api/config.json
    manifest-file: .github/release_please/api/manifest.json
```

### Which package a commit releases

A commit releases every package whose folder it changes; its scope doesn't
count. The root package (`.`) gets every commit, so list each other
component's folder in its `exclude-paths`. Keep each PR inside one package
when it should release only that one, and add this rule to the repository's
`AGENTS.md` or contributing guide.

## Check an existing setup

When the repository already uses release-please, compare the whole setup
with this skill before you answer, even when the question is about one
failure. Report every difference, not only the one in the error:

1. **Recent runs.** Read the failed step with
   `gh run list --workflow <file>` and `gh run view <id> --log-failed`.
2. **Layout.** Each component has
   `.github/release_please/<component>/config.json` and `manifest.json`.
   Move root files (`.release-please-config.json`), flat files
   (`app-config.json`), and a `.github/release-please/` folder there with
   `git mv`, split a multi-component config into one folder each, and update
   the workflow paths.
3. **Workflow name.** Rename `release-please.yaml` to `release.yaml` with
   `git mv`.
4. **Release PR title.** Each config sets the title as in
   [Required layout](#required-layout): `chore(${component})` in a monorepo,
   `chore:` for a single package. A pattern with `${component}` next to
   `"include-component-in-tag": false` gives `chore(): vX.Y.Z`.
5. **Manifest.** A never-released package is left out of the manifest, with
   `initial-version` in its config. A `0.0.0` counts as a release, so a first
   release with only `fix:` commits would be `0.0.1`.
6. **Repository settings.** PR creation is allowed
   (`gh api repos/<owner>/<repo>/actions/permissions/workflow` returns
   `can_approve_pull_request_reviews: true`), and only squash merging is on,
   with the PR title as its message.
7. **Token.** `RELEASE_PLEASE_TOKEN` is set (`gh secret list`) when the
   Release PR needs its checks or a tag starts another workflow.
8. **Version files.** Every extra file has its `x-release-please-version`
   marker, and a `.yaml` extra file has `"type": "generic"`.

## Troubleshooting

- **No Release PR.** (1) Only `feat:`, `fix:`, and `deps:` are releasable.
  Read the squashed subjects on `main` (`git log --oneline`): a subject
  without a type is ignored, so add the PR title check (step 6). (2) For a
  first release (empty manifest, `initial-version`), any type works if it's
  in `changelog-sections`. A repo whose only new commit is `ci:` logs "No
  user facing commits found"; land a `chore:` commit. (3) A stale
  `autorelease: pending` label on a merged PR makes release-please think a
  release is in progress: remove it. (4) Re-run the `release` workflow from
  the Actions tab.
- **Title is `chore(): vX.Y.Z`.** `${component}` is empty when
  `include-component-in-tag` is `false`. Write the name into the pattern or
  drop the scope ([Required layout](#required-layout)).
- **Two Release PRs open.** Adding, removing, or renaming `component`
  changes the release branch
  (`release-please--branches--main--components--<name>` or
  `release-please--branches--main`). release-please finds its open PR by
  branch, so it orphans the old one and opens another. On the old PR, remove
  `autorelease: pending`, close it, and delete its branch. Without
  `component`, `dart` and `node` use the package name for the branch.
- **Permission error.** The workflow needs `contents`, `issues`, and
  `pull-requests: write`, and step 4 must be enabled.
- **Checks or publish workflow never start.** Set `RELEASE_PLEASE_TOKEN` to a
  PAT (step 1).
- **Unexpected package release.** Check the files the commit changed, not its
  scope, and the root's `exclude-paths`.
- **Wrong version in manifest.** Edit the component's `manifest.json` and
  commit; it is the source of truth. Don't edit it for any other reason.
- **Release PR merged, no tag.** Re-run the `release` workflow on `main`; it
  finds the merged Release PR and tags it. It reads the version from the
  merged PR's title with the current pattern, so a title that doesn't match
  creates no tag ("Bad pull request title"). Rename the PR to match and
  re-run.
- **Changed title pattern.** release-please rewrites an open Release PR only
  when its release notes change, so the old title stays. Before merging,
  rename the PR (`gh pr edit <number> --title "chore: v0.1.0"`) or land a
  commit that shows up in the notes.

## Guardrails

- Merge the Release PR only when the team is ready to ship. It's safe to
  leave it open while changes accumulate.
- Never edit `CHANGELOG.md` entries release-please manages; the next run
  overwrites them.
- Never cancel a `release` run in progress (`cancel-in-progress: false`): a
  run cancelled between the tag and the publish leaves a tag with no release.
- Pin `release-please-action` to a major tag (`@v5`) and let Dependabot
  update it.
