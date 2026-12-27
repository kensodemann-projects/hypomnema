---
name: update-deps
description: >-
  Update patch and minor dependencies for this Flutter app: hosted pub packages,
  a same-major Dart SDK constraint, and npm packages in scripts/ and test/rules/.
  Leave major upgrades unapplied and write update-report.md. Use when the user
  runs /update-deps or asks to update, bump, or upgrade project dependencies.
---

# Update Dependencies

Update **direct** dependencies for this repository. Take patch and minor upgrades. Do not take major upgrades. Leave the tree green, and write `update-report.md` at the repository root.

Cover these manifests:

- Root `pubspec.yaml`: hosted packages in `dependencies` and `dev_dependencies`, plus the Dart SDK constraint in `environment.sdk`
- `scripts/package.json`: the prompt loader
- `test/rules/package.json`: the Firestore rules tests

Do not commit, push, or stage. Do not edit application source to make an upgrade pass. Do not run `npm audit fix` or take a major in order to clear a warning. Do not run `flutter upgrade`, `flutter pub upgrade --major-versions`, or change the Flutter SDK, the Flutter version in `.github/workflows/flutter_ci.yml`, Node, or npm itself.

## Version policy

Compare the version written in the manifest specifier (the number inside `^` or `~`, or an exact pin) to the newest published version. That specifier number is the classification base. Do not classify from the installed lockfile version.

| Delta | Action |
| ----- | ------ |
| Patch | Take it |
| Minor | Take it, and record new features in the report |
| Major | Do not take it. Research breaking changes and record them in the report |

- Only consider the same release channel. If the specifier's version is stable, the target is the latest **stable** version with the same major. Do not move onto a pre-release, `next`, `beta`, or `dev` tag.
- "Take it" means the installed version becomes that target, and the range operator stays as it is (`^`, `~`, or an exact pin). `^7.1.0` → `^7.3.0` when `7.3.0` is the latest `7.x`. `~1.2.3` → `~1.8.1`. An exact pin stays exact: `4.5.0` → `4.5.1`.
- Skip SDK packages (`sdk: flutter` and any other `sdk:` entry). Skip transitive packages.
- A `peerDependencies` range that would move its major is a major upgrade. Do not take it.
- For `environment.sdk`, classify from the version written in that constraint. Take a same-major bump only when `dart --version` already satisfies the new constraint, and when the Dart SDK bundled with the Flutter version pinned in `.github/workflows/flutter_ci.yml` also satisfies it. Otherwise leave the constraint and say why in the chat summary. Do not add or bump `environment.flutter`.

## Workflow

### 1. Detect the project

Work from the repository root. Require `pubspec.yaml`. Update `scripts/` and `test/rules/` when those `package.json` files exist. If one npm folder is missing, update the rest and say so.

This skill is the one for this repository. Do not stop because the app is Flutter, and do not hand the run to a generic npm or pnpm skill.

### 2. Baseline

Install first and save the full output. This is the warning baseline.

```bash
make get
npm --prefix scripts ci
npm --prefix test/rules ci
```

Then run the commit gate: `make web`, then `make check`.

`npm outdated` exits 1 when packages are outdated. That is not a baseline failure.

If install, `make web`, or `make check` fails, stop. Change nothing. Do not write `update-report.md`. Tell the user which command failed.

The Firebase CLI notice that another emulator suite is already running for project `kws-hypomnema` does not fail the gate. Ignore Flutter's own "new version available" line, npm funding notices, and npm's "new version available" line.

### 3. Classify

Record, for every direct dependency and for `environment.sdk`, the name, manifest path, original specifier, and installed version. Keep this record until the run is finished. Copy these files to a temp directory outside the repo, and delete that temp directory when the run is finished:

- `pubspec.yaml`
- `pubspec.lock`
- `scripts/package.json`
- `scripts/package-lock.json`
- `test/rules/package.json`
- `test/rules/package-lock.json`

List outdated packages:

```bash
flutter pub outdated --json
npm --prefix scripts outdated --json
npm --prefix test/rules outdated --json
```

From `flutter pub outdated --json`, use only entries whose `kind` is `direct`. Confirm the latest stable version:

- Pub: `https://pub.dev/api/packages/<name>` or the package page on pub.dev. Ignore pre-release versions.
- npm: `npm view <pkg> version`, or `npm view <pkg> versions --json` when you need the set.
- Dart SDK: `https://storage.googleapis.com/dart-archive/channels/stable/release/latest/VERSION`

Classify against the version written in the specifier, not against the installed version. The installed version recorded above is the rollback target. For pub, `upgradable` is only the top of the current constraint. For npm, `wanted` is only the top of the current range. Do not use either as the target when a newer same-major version exists.

### 4. Apply patch and minor updates

Skip every major. Update the remaining packages by editing the specifier, then install so the lockfiles match:

```bash
flutter pub get
npm --prefix scripts install
npm --prefix test/rules install
```

### 5. Verify

Run `make web`, then `make check`, with the new set of dependencies installed.

Treat the update as broken when either command fails, or when an install prints a **new** warning or error that was not in the baseline. Ignore the same notices listed in Baseline. Deprecation warnings, peer-dependency warnings, SDK constraint failures, and install errors count.

### 6. Roll back failures

When verification fails, restore a clean tree. Do not patch source to keep the new version.

1. Find the smallest set of upgraded dependencies responsible. Bisect when several were upgraded together: restore half, reinstall, and re-run the failing check.
2. Roll each responsible dependency back to the **installed version recorded in step 3**, including its original specifier and lockfile resolution. Restore the temp copies, then re-apply only the upgrades that still pass.
3. Re-run the installs from step 4, then `make web` and `make check`. The final tree must match the baseline: same gate clean, and no new install warnings.
4. If the failure remains after every candidate is rolled back, restore the temp copies entirely, reinstall, and report that the update was aborted.

Each rolled-back dependency becomes an issue in the report. A minor that was rolled back does not also appear under New Features.

### 7. Research

Use release notes, changelogs, or migration guides from the package. Do not invent features or breaking changes. If notes for a package cannot be found, say so in the chat summary and omit that package from the section.

- Pub: `https://pub.dev/packages/<name>/changelog`, then the repository linked from the pub.dev package page.
- npm: prefer the repository linked from `npm view <pkg> repository`.
- Dart SDK: `https://dart.dev/guides/whats-new` and `https://github.com/dart-lang/sdk/blob/main/CHANGELOG.md`.

**New features** — For each **applied** minor (and any applied patch whose notes actually add a feature), list distinct user-facing features introduced after the old installed version, up through the version now installed. Skip bugfix-only releases.

**Breaking changes** — For each dependency whose latest version is a new major, research the breaking changes on the way from the installed major to that latest major. Do not install it. For each change, decide whether it applies by searching this project for the affected API, import, config, or behavior.

### 8. Write the report

Write `update-report.md` at the repository root. Overwrite an older report from this skill. Always include all three headings. Under a heading with no entries, write `None.`

In the chat, summarize counts only: packages upgraded, packages rolled back, majors left in place, whether the Dart SDK constraint moved, and the report path. Do not paste the report.

## Report format

Tags are three digits, start at `001`, and number independently inside each section. Put the tag on its own line directly under the heading it belongs to. Include the manifest path in each package heading so pub and npm entries stay distinct.

```markdown
# Issues

## <package> (<manifest>) <installed> → <attempted>

[ISS-001]

**Rolled back to:** <installed version>

**Synopsis:** What failed (`make web`, `make check`, or the new install warning or error) and the relevant output.

**Proposed fix:** A concrete fix when one applies. Omit this line when none does.

# New Features

## <package> (<manifest>) (<installed> → <applied>)

### <feature name>

[FEAT-001]

What the feature is, and a link to the release note or changelog.

# Breaking change

## <package> (<manifest>) (<installed> → <latest>, not upgraded)

### <breaking change>

[BRK-001]

**Applies to this project:** Yes

What changed, where this project uses it (file and symbol), and a suggested update with a code example taken from that usage. Do not apply the example.

### <another breaking change>

[BRK-002]

**Applies to this project:** No

What changed, and why this project does not hit it.
```

- **Issues** — One `##` per rolled-back dependency. When two dependencies only fail together, say that in each synopsis.
- **New Features** — One `##` per library, alphabetical. One `###` per distinct feature. Number `[FEAT-NNN]` across the whole section.
- **Breaking change** — One `##` per library, alphabetical. One `###` per specific change. Number `[BRK-NNN]` across the whole section. Always state whether it applies. Include a suggested-update example only when it applies.

## Example shape

The following shows structure only. Replace every fact with the packages, notes, and project usage from the current run.

````markdown
# Issues

## fake_cloud_firestore (pubspec.yaml) 4.5.0 → 4.5.1

[ISS-001]

**Rolled back to:** 4.5.0

**Synopsis:** `make check` failed in `test/features/journal/data/journal_repository_test.dart`. `4.5.1` rejects a missing field that the fake accepted.

**Proposed fix:** Adjust the fake setup in that test, then retry `4.5.1`.

# New Features

## material_ui (pubspec.yaml) (1.13.0 → 1.14.0)

### Compact dialog padding

[FEAT-001]

Material 1.14 adds a compact padding token for dialogs. See the 1.14 changelog.

# Breaking change

## firebase-admin (scripts/package.json) (13.10.0 → 14.7.0, not upgraded)

### credential helper moved

[BRK-001]

**Applies to this project:** Yes

`scripts/load-prompts.mjs` imports `applicationDefault` from `firebase-admin/app`.

**Suggested update:**

```js
import { applicationDefault, initializeApp } from "firebase-admin/app";
```

Point the import at the path named in the 14.0 migration guide.
````
