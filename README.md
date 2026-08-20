# HomebrewApp

HomebrewApp is a native macOS SwiftUI app for browsing, installing, and maintaining Homebrew formulae and casks.

![HomebrewApp package browser showing an installed package from an untrusted tap, its Trust Tap action, and the console dock.](app/HomebrewApp/HomebrewApp/HomebrewApp.docc/package-browser.png)

## Features

### Browse installed packages

- Load cached package information immediately, then refresh it from Homebrew.
- Search formulae and casks by name or description.
- Filter by outdated state, package type, multiple installed versions, the latest upgrade result, or packages from untrusted taps.
- Sort by name, installed size, or update date.
- Inspect summaries, homepage links, installation dates, identifiers, installed versions, formula dependencies, and installed dependents.
- Follow an installed dependency or dependent directly to that formula's package information.
- Identify packages from untrusted taps by their warning badge, then trust the contributing tap from the package detail view.

### Discover and install packages

- Search the public Homebrew formula registry together with formulae and casks from installed taps.
- Inspect package metadata, aliases, versions, and dependencies before installation.
- Install formulae and casks with type-qualified Homebrew commands.
- Keep the one-click install action, or choose **Install with options…** beside it to add validated flags and review the command first.
- Preserve fully qualified names for third-party tap packages to avoid selecting an identically named package from another source.
- Add, refresh, and remove Homebrew taps without leaving the app.
- Review official, trusted, and untrusted taps in a dedicated trust panel, expand each tap to see its formulae and casks, and jump from an installed package name to its package details.

### Run custom installs

- Use **Custom Install** for a guided formula or cask install with optional Homebrew flags.
- Use the **Command Runner** picker for package operations, Homebrew maintenance, missing-dependency checks, environment diagnostics, and vulnerability checks.
- Preview the exact command and follow live output, completion, failure, or cancellation in place.
- Pass parameters as validated arguments; shell operators, redirects, additional package targets, and arbitrary commands are rejected.

### Maintain Homebrew

- Upgrade, reinstall, force reinstall, or delete a selected package.
- Make an installed version active, upgrade it, or remove it.
- Run `brew update` followed by `brew upgrade --no-ask` for every outdated, unpinned package.
- Optionally run `brew cleanup` after a successful bulk upgrade; cleanup is enabled by default.
- Review per-package success and failure badges and filter the package list by the latest result.
- Follow ordered command progress, warnings, and errors in a color-coded console through the final output line.

### Customize and export

- Choose the system appearance, light or dark mode, or one of several color themes.
- Enable or disable the Homebrew provider while keeping cached package data.
- Export the current package inventory as formatted JSON.
- Keep tap trust checks enabled by default, with an explicit advanced override in Settings.

## Requirements

- macOS 26.5 or later
- A working [Homebrew](https://brew.sh/) installation
- Xcode 27 beta 3 or later to build from source

Homebrew must be installed in `/opt/homebrew`, `/usr/local`, or another directory already present in the app's inherited `PATH`. HomebrewApp launches `brew` directly through `/usr/bin/env` with an argument array; it does not evaluate package names or install parameters as shell commands.

## Build from source

1. Clone this repository.
2. Open `app/HomebrewApp/HomebrewApp.xcodeproj` in Xcode 27 or later.
3. Select the **HomebrewApp** scheme and run it on **My Mac**.

To update `main`, create a Release build, install it in `/Users/sden/Applications`, and open it, run the installation script from the repository root:

```sh
./build-and-install.sh
```

The script uses a fast-forward-only update from `origin/main`, so it stops instead of rewriting local history. If HomebrewApp is running, it asks before closing and replacing it. The previous app is restored automatically if installation fails. The installed build is unsigned and intended for local use on this Mac.

To build from the command line without installing the app:

```sh
xcodebuild build \
  -project app/HomebrewApp/HomebrewApp.xcodeproj \
  -scheme HomebrewApp \
  -destination 'platform=macOS' \
  CODE_SIGNING_ALLOWED=NO
```

## Security

Some cask operations need administrator access. HomebrewApp creates a temporary user-only `SUDO_ASKPASS` helper that displays a native hidden-password dialog. The password is passed directly to `sudo`, is never stored in app state or logs, and the helper is removed when the command exits.

![HomebrewApp administrator password prompt displayed while a package operation is running.](app/HomebrewApp/HomebrewApp/HomebrewApp.docc/administrator-password-prompt.png)

Custom command parameters are tokenized without shell evaluation. Every extra value must be an option, option values use `--option=value`, and package type comes from the separate Formula/Cask control. The command runner exposes only its native allow-list, keeps at most one package target, and prevents command chaining or redirection.

The **Disable tap trust checks** setting is off by default. The Tap Trust panel can trust or untrust a specific tap, while warning badges, the **From Untrusted Taps** filter, and the package-level **Trust Tap…** action help review installed packages before granting whole-tap trust. Prefer fully qualified package names and enable the broader override only when you understand and trust the affected third-party taps.

## Documentation

Read the complete user guide at [hap.rewheels.xyz](https://hap.rewheels.xyz/), including package browsing, discovery, tap management, maintenance workflows, settings, and export.
