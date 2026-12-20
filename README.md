# ios-builder

Builds an unsigned `.ipa` from a public iOS project repo on GitHub Actions (macOS runner).
No Apple account or certificate is needed. The app is ad-hoc signed, ready for sideloading tools that re-sign it.

Supported project types: **Swift**, **KMP**, **Flutter**, **React Native** (incl. Expo).

## Usage

1. Go to **Actions → Build IPA → Run workflow**.
2. Fill the inputs and run.
3. Download the `.ipa` from the run's **Artifacts**.

| Input | Description |
|---|---|
| `repo_url` | Public git URL or `owner/repo`. Empty = build the bundled demo. |
| `project_type` | `kmp`, `swift`, `flutter`, `react-native` |
| `ref` | Branch, tag or commit. Empty = default branch. |
| `project_path` | Project folder inside the repo. Empty = repo root, or the first folder with `gradlew` / `pubspec.yaml` / `package.json` (KMP / Flutter / RN). |
| `scheme` | Xcode scheme (Flutter: flavor). Empty = auto-detected. |
| `configuration` | `Release` or `Debug` |
| `xcode_version` | e.g. `16.4`. Empty = runner default. |
| `java_version` | JDK for KMP (default `17`). |
| `node_version` | Node.js for React Native (default `22`). |
| `flutter_version` | e.g. `3.29.0`. Empty = latest stable. |

## What each type does

- **Swift**: runs `xcodegen` if there is a `project.yml` and no `.xcodeproj`, `pod install` if there is a `Podfile`, then archives.
- **KMP**: sets up JDK/Gradle, runs `pod install` if needed, then archives the Xcode project (its Run Script builds the Kotlin framework).
- **Flutter**: `flutter pub get` and `flutter build ios --no-codesign`.
- **React Native**: installs JS deps (npm/yarn/pnpm/bun), runs `expo prebuild` if there is no `ios` folder, `pod install`, then archives.

If the build fails, the full `xcodebuild` log is uploaded as the `xcodebuild-log` artifact.

Flutter `Debug` builds can't launch on a device without a debugger; use `Release`.

## Layout

- [.github/workflows/build-ipa.yml](.github/workflows/build-ipa.yml): the workflow.
- [scripts/](scripts): `build-xcode.sh` (finds workspace/project + scheme, archives unsigned), `pod-install.sh`, `package-ipa.sh` (makes the `.ipa`).
- [demo/kmp](demo/kmp): Compose Multiplatform demo app (Android, iOS, Desktop). Built when `repo_url` is empty.
