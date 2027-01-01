# Contributing to Launch-R

Thanks for your interest in contributing! Launch-R is free, open-source software built for everybody & any help is welcome, whether that's code, bug reports, or ideas.

---

## Reporting Bugs & Requesting Features

Found something broken? Have an idea? You can reach out however works best for you:

- **GitHub Issues** - preferred for bugs and feature requests so they're tracked
- **GitHub Discussions** - great for open-ended ideas or questions
- **Wherever** - if you find another way to reach me, that's fine too

When reporting a bug, try to include:
- Your Android version and device
- Steps to reproduce the issue
- What you expected vs. what actually happened
- Logs or screenshots if you have them

---

## Project Structure

A quick map of `lib/` so new code ends up in the right place:

| Folder        | Contains |
|----------------|----------|
| `models/`      | Plain data classes - `LItem` and its subclasses, `LauncherApp`, the `Zone`/`IconShape` enums. No Flutter UI code here. |
| `providers/`   | App state - `LauncherModel` (apps, layout, persistence), `LauncherSettings` (theme, layout, prefs) and `ShellController` (drawer, folders, dragging), all `ChangeNotifier`s consumed via `provider`. |
| `screens/`     | Full-page routes - the launcher shell. |
| `services/`    | Platform/IO integrations and helpers - the native launcher bridge, backup, fonts, icon cache, search, launch history. |
| `theme/`       | `LaunchRTheme`, motion, fonts and icon shapes. |
| `widgets/`     | Reusable UI pieces used within the shell (home, drawer, folders, sheets). |

If you're not sure where something goes, look at what it's most similar to and put it next to that.

Native Android code (apps, icons, widgets, shortcuts, notifications) lives in `android/app/src/main/kotlin/`.

## Contributing Code

1. **Open an issue first** for anything significant, it avoids duplicate work and lets us align before you invest time writing code
2. Fork the repo and create a branch from `main`
3. Make your changes, keep commits focused and readable
4. Test on a real device if possible, not just an emulator
5. Open a pull request with a clear description of what you changed and why

### Guidelines

- Follow the existing code style & when in doubt, match what's already there
- Keep pull requests scoped to one thing; big mixed PRs are hard to review
- Update the `CHANGELOG.md` under `[Unreleased]` with any user-facing changes
- Bump `pubspec.yaml` only if we've agreed on a version bump
- Run `flutter analyze --no-fatal-infos` before pushing, CI runs it on every pull request

### Code Style

- State management is `provider` + `ChangeNotifier`. Read app state with `context.watch<T>()` when the widget should rebuild on change, or `context.read<T>()` for one-off actions (e.g. inside a button's `onPressed`).
- Theming goes through `LaunchRTheme.of(context)` please don't hardcode colors that should adapt to the active theme or accent.
- Animation durations and curves come from `Motion`, so that **Reduce animations** keeps working.
- Data models (`LItem` and its subclasses) are immutable; replace an item (using `copyWith(...)` where it exists) rather than mutating its fields.
- In `services/`, failures from platform calls are caught and logged with `debugPrint` where possible, since a silently skipped feature beats a crashing home screen. Backup and restore is the exception: it throws `BackupException` so the user can be told what went wrong.

### Architecture Notes

A few spots that are easy to break without realizing it:

- **Layout changes (`LauncherModel._commit`)**: changes to the drawer, dock or home pages should go through `LauncherModel` methods that finish with `_commit()`, which tidies the drawer, updates the UI and schedules a save. Don't edit the lists from a widget.
- **Native bridge (`services/launcher_channel.dart`)**: `LauncherChannel` talks to `MainActivity.kt` over a `MethodChannel`. Wrap new calls in `_safe` where a `null` result is acceptable, and handle that `null`. A new call needs both sides: the Dart method and a branch in `handle()`.
- **`Zone` branching**: items live in `Zone.home`, `Zone.dock` or `Zone.drawer`, and they don't behave the same. Dragging from the drawer to home copies the app instead of moving it, and drawer folders only accept apps. If you touch drag and drop or folders, test all three.
- **Widgets on the grid**: a widget sits in its top-left slot and the other slots it covers hold a `WidgetCover` placeholder. Code that walks a home page needs to handle both.
- **Backup (`services/backup_service.dart`)**: saved preferences are included in backups automatically. If a new one only makes sense on the device that created it (a file path, for example), add it to `_deviceKeys`.

### Privacy & Telemetry Checklist

Before opening a PR, double check:

- [ ] No new dependency added to `pubspec.yaml` makes network calls, phones home, or includes analytics/crash-reporting SDKs
- [ ] No new persistence mechanism introduced, `shared_preferences` is how Launch-R stores its data today. If your feature seems to need a database or cloud sync, open an issue to discuss it first rather than building it into a PR
- [ ] No `INTERNET` permission added to the release manifest (the debug and profile ones are only for Flutter development)
- [ ] Any new Android permission is explained in the PR description

### What's welcome

- Bug fixes
- Performance improvements
- Accessibility improvements
- New features that fit a home launcher (home screen, app drawer, folders, widgets, gestures, theming, etc)

### What to check first

- There's no open issue or PR already covering your change
- The change aligns with Launch-R's philosophy: offline-first, no tracking, no ads

---

## Project Philosophy

Launch-R is FOSS software built for people, not profit. Contributions should respect that:

- No telemetry, analytics, or data collection of any kind
- No external dependencies that phone home
- Privacy is non-negotiable

---

## Development Setup

Launch-R pins an exact Flutter version in `pubspec.yaml` (currently `3.41.2`, see the `environment:` block) rather than a range. This isn't a typo, it keeps build output consistent (which matters for F-Droid reproducible builds) and avoids "works on my machine" issues from contributors on a different Flutter version. Please match it rather than using whatever Flutter you already have installed, especially before reporting a build issue.

1. Check your installed version: `flutter --version`. If it doesn't match the version pinned in `pubspec.yaml`, you have a couple of options:

   * **[FVM](https://fvm.app/) (recommended)** it lets you install and switch between Flutter versions per-project without touching your global install:

     ```bash
     dart pub global activate fvm
     fvm install 3.41.2
     fvm use 3.41.2
     fvm flutter pub get
     fvm flutter run
     ```

   * **Manual install** clone the Flutter SDK and check out the matching tag/commit for that version, then add it to your `PATH` (or point your IDE's Flutter SDK path at it) instead of your existing install.

2. Clone your fork: `git clone https://github.com/YOUR_USERNAME/Launch-R.git`
3. Install dependencies: `flutter pub get` (or `fvm flutter pub get` if using FVM)
4. Install/select the right JDK - see below, this part seems to trip up more people than the Flutter version does
5. Accept the Android SDK licenses - see below
6. Run on a connected device or emulator: `flutter run` (or `fvm flutter run`)

If `pubspec.yaml`'s pinned version is ever bumped, that'll be called out in the PR that does it - if you maintain a fork or long-running branch, it's worth re-checking this section after pulling `main`.

Some of Launch-R's dependencies may report newer versions being available when you run `pub get` (e.g. `flutter pub outdated`). You don't need to act on these yourself, they're usually held back by a constraint (often another package, or a major/minor bump that could break something) and get bumped intentionally once that's sorted out.

### JDK Version

Building the Android app requires **JDK 21** (e.g. [Eclipse Temurin 21](https://adoptium.net/temurin/releases/?version=21)). A mismatched JDK is the single most common build failure, and shows up as a Gradle configuration error rather than anything obviously Java-related, so it's easy to misread.

Once JDK 21 is installed, Gradle needs to actually be pointed at it:

* **Command line**: set `JAVA_HOME` to your JDK 21 install directory before running `flutter run` / `flutter build`.
* **Android Studio**: `Settings → Build, Execution, Deployment → Build Tools → Gradle → Gradle JDK`, and pick the JDK 21 entry.

After changing this, do a clean build (`flutter clean` then rebuild) rather than an incremental one, stale Gradle caches can otherwise keep using the old JDK.

### Android SDK Licenses

The build will also fail if the required Android SDK/NDK license hasn't been accepted, with an error like:

```
Failed to install the following Android SDK packages as some licences have not been accepted.
```

Fix this with:

```bash
sdkmanager --licenses
```

**Don't run this with `sudo`** if your SDK install is user-owned, doing so can write the accepted licenses to root's home directory instead of the SDK's `licenses/` folder, so Gradle still won't see them accepted even though `sdkmanager` reported success. If your SDK directory itself is root-owned (common on some Linux package-manager installs) and you can't `chown` it, either:

* run `sdkmanager --licenses --sdk_root=/path/to/your/sdk` explicitly with `sudo`, or
* switch to a user-owned SDK entirely:

  ```bash
  mkdir -p ~/Android/Sdk
  export ANDROID_SDK_ROOT=~/Android/Sdk
  export ANDROID_HOME=~/Android/Sdk
  ```

  (add those exports to your shell profile so they persist), then re-run `sdkmanager --licenses`.

### If you're still stuck

If a build still won't succeed locally after checking the above, forking the repo and letting **GitHub Actions** build it is a reliable fallback: push to your fork, let the workflow run, then grab the APK from the build artifacts. CI signs it with a debug key, so you can install it for testing, but it won't install over an official release (the signatures don't match).

---

## License

By contributing, you agree that your contributions will be licensed under the same [GPL-3.0 License](LICENSE) that covers this project.
