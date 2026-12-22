# Release Please — Reference Templates

Templates for the layout in [SKILL.md](SKILL.md#required-layout). They use
`app` as the component; replace it with yours.

## Workflow with a path filter

The `release.yaml` workflow is in [SKILL.md](SKILL.md#1-create-the-workflow).
To keep a docs site or other folder from triggering a Release PR, filter its
paths:

```yaml
on:
  push:
    branches:
      - main
    paths:
      - "**"
      - "!.github/workflows/site.yaml"
      - "!site/**"
```

## Config file

All templates go in `.github/release_please/<component>/config.json`.

### General

```json
{
  "$schema": "https://raw.githubusercontent.com/googleapis/release-please/main/schemas/config.json",
  "changelog-sections": [
    { "type": "feat", "section": "Features" },
    { "type": "fix", "section": "Bug Fixes" },
    { "type": "refactor", "section": "Refactors" },
    { "type": "chore", "section": "Miscellaneous Chores" },
    { "type": "docs", "section": "Docs" }
  ],
  "pull-request-header": ":rotating_light: There are changes ready for release :rocket:\n\nℹ Merge this PR once the team confirms the release is ready.\n",
  "packages": {
    ".": {
      "release-type": "simple",
      "component": "app",
      "pull-request-title-pattern": "chore(${component}): v${version}",
      "component-no-space": true,
      "changelog-path": "CHANGELOG.md"
    }
  }
}
```

### Dart/Flutter package

Add `changelog-sections` and `pull-request-header` from the general template.
Remove `extra-files` if the package has no version constant; each extra file
needs an `x-release-please-version` marker. `${component}` is empty when
`include-component-in-tag` is `false`, so the pattern holds the name. When
the repo holds only this package, drop `component` and `component-no-space`
and use `"chore: v${version}"`
([single package](SKILL.md#required-layout)).

```json
{
  "$schema": "https://raw.githubusercontent.com/googleapis/release-please/main/schemas/config.json",
  "packages": {
    ".": {
      "release-type": "dart",
      "component": "app",
      "include-component-in-tag": false,
      "pull-request-title-pattern": "chore(app): v${version}",
      "component-no-space": true,
      "changelog-path": "CHANGELOG.md",
      "extra-files": ["lib/src/version.dart"]
    }
  },
  "exclude-paths": [".github", "CONTRIBUTING.md"]
}
```

### Flutter app in a workspace

Mark the app's version line with `# x-release-please-version` (see
[SKILL.md](SKILL.md#flutter-apps)).

```json
{
  "$schema": "https://raw.githubusercontent.com/googleapis/release-please/main/schemas/config.json",
  "packages": {
    ".": {
      "release-type": "simple",
      "component": "app",
      "pull-request-title-pattern": "chore(${component}): v${version}",
      "component-no-space": true,
      "changelog-path": "CHANGELOG.md",
      "initial-version": "0.1.0",
      "extra-files": [
        { "type": "generic", "path": "packages/app/pubspec.yaml" }
      ]
    }
  }
}
```

## Monorepo

One folder per component, each with its own config, manifest, Release PR,
tag, and changelog. Each `manifest.json` starts as `{}` (never released) and
lists only its own package, keyed by its path (`"packages/api": "0.3.0"`).

### App and API

An app at the root and an API in `packages/api`, tagged `app-v0.2.0` and
`api-v0.3.0`.

`.github/release_please/app/config.json`:

```json
{
  "$schema": "https://raw.githubusercontent.com/googleapis/release-please/main/schemas/config.json",
  "bootstrap-sha": "<full commit sha>",
  "label": "autorelease: pending,release: app",
  "packages": {
    ".": {
      "release-type": "simple",
      "component": "app",
      "include-component-in-tag": true,
      "pull-request-title-pattern": "chore(${component}): v${version}",
      "component-no-space": true,
      "initial-version": "0.1.0",
      "exclude-paths": ["packages/api"],
      "extra-files": [
        { "type": "generic", "path": "packages/app/pubspec.yaml" }
      ]
    }
  }
}
```

`.github/release_please/api/config.json`:

```json
{
  "$schema": "https://raw.githubusercontent.com/googleapis/release-please/main/schemas/config.json",
  "bootstrap-sha": "<full commit sha>",
  "label": "autorelease: pending,release: api",
  "packages": {
    "packages/api": {
      "release-type": "dart",
      "component": "api",
      "include-component-in-tag": true,
      "pull-request-title-pattern": "chore(${component}): v${version}",
      "component-no-space": true,
      "initial-version": "0.1.0"
    }
  }
}
```

`.github/workflows/release.yaml`, one step per config in the same job:

```yaml
jobs:
  release:
    runs-on: ubuntu-latest
    steps:
      - name: 🏷️ Release Please (app)
        uses: googleapis/release-please-action@v5
        with:
          token: ${{ secrets.RELEASE_PLEASE_TOKEN || secrets.GITHUB_TOKEN }}
          config-file: .github/release_please/app/config.json
          manifest-file: .github/release_please/app/manifest.json

      - name: 🏷️ Release Please (api)
        uses: googleapis/release-please-action@v5
        with:
          token: ${{ secrets.RELEASE_PLEASE_TOKEN || secrets.GITHUB_TOKEN }}
          config-file: .github/release_please/api/config.json
          manifest-file: .github/release_please/api/manifest.json
```

### Dart package and docs site

A pub.dev package at the root, tagged `v1.2.0` so `pub_publish.yaml` matches
it, and a docs site in `site/`, tagged `site-v1.2.0`. The workflow runs one
step per config, as above. Manifests: `{ ".": "1.2.0" }` and
`{ "site": "1.2.0" }`.

`.github/release_please/my_package/config.json` (add `changelog-sections` and
`pull-request-header` from the general template):

```json
{
  "$schema": "https://raw.githubusercontent.com/googleapis/release-please/main/schemas/config.json",
  "label": "autorelease: pending,release: my_package",
  "packages": {
    ".": {
      "release-type": "dart",
      "component": "my_package",
      "include-component-in-tag": false,
      "pull-request-title-pattern": "chore(my_package): v${version}",
      "component-no-space": true,
      "changelog-path": "CHANGELOG.md",
      "extra-files": ["lib/src/version.dart"],
      "exclude-paths": ["site", ".github", "CONTRIBUTING.md"]
    }
  }
}
```

`.github/release_please/site/config.json`:

```json
{
  "$schema": "https://raw.githubusercontent.com/googleapis/release-please/main/schemas/config.json",
  "label": "autorelease: pending,release: site",
  "packages": {
    "site": {
      "release-type": "node",
      "component": "site",
      "include-component-in-tag": true,
      "pull-request-title-pattern": "chore(${component}): v${version}",
      "component-no-space": true,
      "changelog-path": "CHANGELOG.md"
    }
  }
}
```

## pub.dev publish workflow

`.github/workflows/pub_publish.yaml`, started by the release tag. Pin `sdk`
to a version (`"3.5.0"`) for reproducible builds.

```yaml
name: pub_publish

on:
  push:
    tags:
      - "v[0-9]+.[0-9]+.[0-9]+*"
  workflow_dispatch:

jobs:
  publish:
    permissions:
      id-token: write # Required for OIDC authentication with pub.dev
    runs-on: ubuntu-latest
    steps:
      - name: 📚 Git Checkout
        uses: actions/checkout@v4

      - name: 🎯 Setup Dart
        uses: dart-lang/setup-dart@v1
        with:
          sdk: stable

      - name: 📦 Install Dependencies
        run: dart pub get

      - name: 📢 Publish
        run: dart pub publish --force
```

## PR title check

`.github/workflows/semantic_pull_request.yaml`. It runs only when the title
can change. Make it a required check in the branch rules.

```yaml
name: semantic_pull_request

on:
  pull_request:
    types:
      - opened
      - edited
      - reopened
    branches:
      - main

permissions:
  pull-requests: read

jobs:
  semantic_pull_request:
    uses: VeryGoodOpenSource/very_good_workflows/.github/workflows/semantic_pull_request.yml@v2
```

## PAT (Personal Access Token)

Set `RELEASE_PLEASE_TOKEN` to a fine-grained PAT scoped to the repository
(a classic PAT needs the `repo` scope):

| Permission    | Access       | Why                              |
| ------------- | ------------ | -------------------------------- |
| Contents      | Read & write | Push the release branch, tags    |
| Pull requests | Read & write | Open and update Release PRs      |
| Issues        | Read & write | Manage the `autorelease:` labels |

## Release PR lifecycle labels

| Label                    | Meaning                                                     |
| ------------------------ | ----------------------------------------------------------- |
| `autorelease: pending`   | Release PR is open and waiting to be merged                 |
| `autorelease: tagged`    | Release PR was merged; tag was created                      |
| `autorelease: published` | GitHub Release was published (set by your publish workflow) |

If `autorelease: pending` is stuck on a closed PR, remove it manually and
re-run the `release` workflow.

## Useful links

- [release-please repository](https://github.com/googleapis/release-please)
- [release-please-action](https://github.com/googleapis/release-please-action)
- [Conventional Commits spec](https://www.conventionalcommits.org/en/v1.0.0/)
- [Semantic Versioning](https://semver.org/)
- [Publishing Dart packages](https://dart.dev/tools/pub/publishing)
- [pub.dev automated publishing](https://dart.dev/tools/pub/automated-publishing)
- [release-please manifest config docs](https://github.com/googleapis/release-please/blob/main/docs/manifest-releaser.md)
- [release-please customizing docs](https://github.com/googleapis/release-please/blob/main/docs/customizing.md)
