# Issues

## firebase_auth (pubspec.yaml) 7.1.0 → 7.2.0

[ISS-001]

**Rolled back to:** 7.1.0

**Synopsis:** `make web` failed while compiling `firebase_auth` 7.2.0. The 7.2.0 sources call `FirebaseAuthPlatform.persistWebEmulatorOrigin`, but `flutter pub get` resolved `firebase_auth_platform_interface` 9.2.0, which does not define that member. `firebase_auth` 7.2.0 declares `firebase_auth_platform_interface: ^9.1.2`, so the solver kept 9.2.0. The getter and setter landed in platform interface 9.3.0.

```
../../.pub-cache/hosted/pub.dev/firebase_auth-7.2.0/lib/src/firebase_auth.dart:93:28:
Error: Member not found: 'persistWebEmulatorOrigin'.
      FirebaseAuthPlatform.persistWebEmulatorOrigin;
```

**Proposed fix:** Retry `firebase_auth` 7.2.0 after a release requires `firebase_auth_platform_interface` 9.3.0 or later. Do not add a dependency override to keep 7.2.0 on this tree.

# New Features

## cloud_firestore (pubspec.yaml) (7.2.0 → 7.3.0)

### Web pipeline writes and atomic execute

[FEAT-001]

Cloud Firestore 7.3.0 adds web pipeline writes and atomic execute. See the [7.3.0 changelog](https://pub.dev/packages/cloud_firestore/changelog).

## firebase-tools (test/rules/package.json) (15.37.0 → 15.40.0)

### Emulator download checksums

[FEAT-002]

Firebase CLI 15.38.0 validates SHA-256 checksums for emulator downloads, in addition to MD5 and size. See the [v15.38.0 release notes](https://github.com/firebase/firebase-tools/releases/tag/v15.38.0).

### Public AI Logic and Developer Knowledge commands

[FEAT-003]

Firebase CLI 15.39.0 makes `firebase ailogic:*` commands, the `ailogic` deploy target, and `developerknowledge:*` documentation commands publicly available. See the [v15.39.0 release notes](https://github.com/firebase/firebase-tools/releases/tag/v15.39.0).

### Public App Check commands

[FEAT-004]

Firebase CLI 15.40.0 makes `firebase appcheck:services:*`, `firebase appcheck:providers:*`, and `firebase appcheck:apps:list` publicly available by default. See the [v15.40.0 release notes](https://github.com/firebase/firebase-tools/releases/tag/v15.40.0).

## material_ui (pubspec.yaml) (1.13.0 → 1.14.0)

### Material 3 Expressive typography

[FEAT-005]

Material 1.14 adds `Typography.material2025` and emphasized `TextTheme` styles such as `TextTheme.titleMediumEmphasized`. Apps opt in by setting `ThemeData.typography`. See the [1.14.0 changelog](https://pub.dev/packages/material_ui/changelog).

### LoadingIndicator

[FEAT-006]

Material 1.14 adds `LoadingIndicator`, `LoadingIndicatorTheme`, and `ThemeData.loadingIndicatorTheme` for the Material 3 Expressive loading indicator. See the [1.14.0 changelog](https://pub.dev/packages/material_ui/changelog).

### Material 3 Expressive buttons

[FEAT-007]

Material 1.14 adds Material 3 Expressive support for `FloatingActionButton` and `TextButton`, including `FloatingActionButtonThemeData.variant` and `TextButtonTheme.variantOf`. See the [1.14.0 changelog](https://pub.dev/packages/material_ui/changelog).

### Platform typeface themes

[FEAT-008]

Material 1.14 adds `Typography.mountainView`, `Typography.redmond`, `Typography.helsinki`, `Typography.cupertino`, and `Typography.redwoodCity`. See the [1.14.0 changelog](https://pub.dev/packages/material_ui/changelog).

### TextMagnifier controller

[FEAT-009]

Material 1.14 adds an optional `controller` to `TextMagnifier`, so `MagnifierController.shown` is false while the magnifier is hidden. See the [1.14.0 changelog](https://pub.dev/packages/material_ui/changelog).

# Breaking change

## @firebase/rules-unit-testing (test/rules/package.json) (5.0.2 → 6.0.0, not upgraded)

### Peer dependency on firebase 13

[BRK-001]

**Applies to this project:** Yes

`@firebase/rules-unit-testing` 6.0.0 declares `peerDependencies.firebase` as `^13.0.0`. `test/rules/package.json` currently pins `firebase` at `12.19.0`. npm would refuse the install while that pin stays on 12.x. See the [rules-unit-testing changelog](https://github.com/firebase/firebase-js-sdk/blob/main/packages/rules-unit-testing/CHANGELOG.md).

**Suggested update:**

```json
{
  "devDependencies": {
    "@firebase/rules-unit-testing": "6.0.0",
    "firebase": "13.5.1",
    "firebase-tools": "15.40.0"
  }
}
```

Move `firebase` to 13 in the same change as `@firebase/rules-unit-testing` 6.

### Node.js 24.12 minimum

[BRK-002]

**Applies to this project:** No

`@firebase/rules-unit-testing` 6.0.0 requires Node `>=24.12.0`. CI uses Node 26, and the local Node is 26.14.0.

## firebase (test/rules/package.json) (12.19.0 → 13.5.1, not upgraded)

### AI Logic template request shape

[BRK-003]

**Applies to this project:** No

Firebase JS SDK 13.0.0 changes `TemplateGenerativeModel.generateContent` and `generateContentStream` to take a `TemplateRequest` object. `test/rules/journal_entries.test.js` imports `firebase/firestore` only. See the [JS SDK 13.0.0 notes](https://firebase.google.com/support/release-notes/js).

### VertexAIBackend removed

[BRK-004]

**Applies to this project:** No

Firebase JS SDK 13.0.0 removes `VertexAIBackend` and `BackendType.VERTEX_AI`. This project does not import `firebase/ai`.

### AI Part and ChatSession type changes

[BRK-005]

**Applies to this project:** No

Firebase JS SDK 13.0.0 refactors `Part` into a discriminated union and exports `ChatSession` as an interface. This project does not use AI Logic types.

### Other deprecated AI APIs removed

[BRK-006]

**Applies to this project:** No

Firebase JS SDK 13.0.0 removes previously deprecated AI APIs, including `AI.location`, `LiveSession.sendMediaChunks()`, and `LiveSession.sendMediaStream()`. This project does not call those APIs.

## firebase-admin (scripts/package.json) (13.10.0 → 14.7.0, not upgraded)

### Node.js 18 and 20 support dropped

[BRK-007]

**Applies to this project:** No

Firebase Admin Node.js SDK 14.0.0 requires Node 22 or newer. The prompt loader runs on the local Node 26.14.0. See the [Admin Node.js 14.0.0 notes](https://firebase.google.com/support/release-notes/admin/node).

### Legacy namespace support removed

[BRK-008]

**Applies to this project:** No

Firebase Admin Node.js SDK 14.0.0 removes the legacy namespace API. `scripts/load-prompts.mjs` already uses the modular entry points:

```js
import { applicationDefault, initializeApp } from "firebase-admin/app";
import { getFirestore } from "firebase-admin/firestore";
```

### Instance ID service removed

[BRK-009]

**Applies to this project:** No

Firebase Admin Node.js SDK 14.0.0 removes the deprecated Instance ID service. This project does not import `firebase-admin/instance-id`.

### Legacy FCM message types removed

[BRK-010]

**Applies to this project:** No

Firebase Admin Node.js SDK 14.0.0 removes `MessagingPayload`, `MessagingOptions`, `DataMessagePayload`, and `NotificationMessagePayload`. The prompt loader does not send Cloud Messaging messages.

## firebase-tools (test/rules/package.json) (15.40.0 → 16.0.1, not upgraded)

### Emulators require Java 25

[BRK-011]

**Applies to this project:** Yes

Firebase CLI 16.0.0 drops emulator support for Java versions before 25. `.github/workflows/flutter_ci.yml` currently sets up Java 21 for `make test`, which starts the Firestore emulator. Local Java is 25.0.1. See the [v16.0.0 release notes](https://github.com/firebase/firebase-tools/releases/tag/v16.0.0).

**Suggested update:**

```yaml
      - name: Set up Java
        uses: actions/setup-java@v5
        with:
          distribution: temurin
          java-version: "25"
```

Raise the CI Java version to 25 before taking `firebase-tools` 16.

### Node.js 20 support dropped

[BRK-012]

**Applies to this project:** No

Firebase CLI 16.0.0 drops Node.js 20. CI uses Node 26, and the local Node is 26.14.0.

### Deprecated firebase.json keys removed

[BRK-013]

**Applies to this project:** No

Firebase CLI 16.0.0 removes deprecated top-level `firebase` and `rules` keys in `firebase.json`, and the deprecated `emulators.apphosting.startCommandOverride` field. This project's `firebase.json` and `firebase.rules-test.json` use `firestore.rules` and the current emulator fields.

### Extensions removed from firebase init

[BRK-014]

**Applies to this project:** No

Firebase CLI 16.0.0 removes the Extensions option from `firebase init` and deprecates `ext` commands. This project does not use Firebase Extensions.

### Dart functions discovery and SDK floor

[BRK-015]

**Applies to this project:** No

Firebase CLI 16.0.0 restricts inherited host environment variables during Dart functions discovery and requires Dart SDK 3.13.3 or newer for Dart functions. This project does not deploy Dart Cloud Functions.

### Task queue function name validation

[BRK-016]

**Applies to this project:** No

Firebase CLI 16.0.0 validates task queue function names against Cloud Tasks queue ID rules at deploy time. This project does not deploy task queue functions.
