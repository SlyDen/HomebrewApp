# Managing Packages

Run Homebrew maintenance tasks from the selected package detail view.

## Overview

The detail pane surfaces the selected package's metadata, installed versions, and available package operations. For formulae, it lists the runtime and build-only dependencies reported by Homebrew, plus installed formulae that depend on the selected formula. Select an installed dependency or dependent to reveal that formula in the package list; relationships involving formulae not installed on this Mac remain informational. Actions are delegated back to `PackageLibrary`, which logs the command, calls the active package service, and refreshes package state when the command completes.

The Discover catalog also delegates new installations to `PackageLibrary`. Formulae use `brew install --formula`, casks use `brew install --cask`, and tap-provided packages retain their fully qualified `user/repository/package` names through command execution and installed-state refresh.

## Explore Formula Relationships

For an installed formula, the package information panel separates runtime dependencies from build-only dependencies. Installed formulae use an arrow row: select the name to move the package-list selection and open that dependency's information. A dependency that is not installed remains visible as informational text without a navigation arrow.

![Installed abseil package information showing navigable dependencies and an installed dependent.](package-dependencies.png)

The **Installed Dependents** section shows the reverse relationship: installed formulae that use the current formula. Build-only relationships are identified separately, and selecting a dependent opens its package information using the same filter-aware navigation as dependencies.

![Installed cmake package information showing formulae that depend on it.](package-dependents.png)

Dependency metadata is loaded from Homebrew's installed-package JSON and retained in the local package cache, so the relationships are available with cached package information as well as after a live refresh. Package size continues to describe installed versions only; dependency metadata is not counted as disk usage.

## Custom Install and Command Runner

Choose **Custom Install** in the sidebar to install a formula or cask by name with optional Homebrew install flags. Choose **Command Runner** to select an approved package operation, Homebrew maintenance task, missing-dependency check, environment diagnostic, or vulnerability check with an expanded output view. Both screens preview the command before it runs, stream progress to the console, support cancellation, and refresh installed packages after commands that can change the inventory.

The Command Runner intentionally exposes only its native operation allow-list; it is not a shell or a general command executor. Extra parameters are parsed as individual Homebrew options. Values must be attached with `--option=value`, and additional package names, reserved type flags, command separators, redirections, substitutions, and control characters are rejected. When the package type is known, HomebrewApp supplies the appropriate `--formula` or `--cask` argument itself.

![Package detail screen with maintenance actions and a Trust Tap action for an untrusted source.](package-browser.png)

Package-level actions include:

- Upgrade
- Reinstall
- Force Reinstall
- Delete
- Trust Tap, when the package comes from an untrusted tap

The Packages menu and package-list toolbar also provide **Upgrade All Packages**. The workflow always runs `brew update` first so Homebrew and formula metadata are current. Only after that mandatory step succeeds does the app run `brew upgrade --no-ask` with no package arguments, upgrading every outdated, unpinned formula and cask. When the cleanup preference is enabled, the app follows a successful upgrade with `brew cleanup` before refreshing the package list.

The package filter menu can narrow the installed list to packages Homebrew currently reports as outdated. Enabling the filter runs `brew update` before refreshing the status with `brew outdated --json=v2`, matching the fresh default package set considered by `brew upgrade`; the app no longer treats a previous SwiftData snapshot or formula metadata as current. The outdated filter composes with package type, multiple-version, tap-trust, latest-upgrade-result, and search filters, appears in the active filter count, and is reset by **Clear Filters**. The refreshed state is retained in the local package cache for fast subsequent display.

As Homebrew moves between packages, the list records a green check for completed upgrades. If the command reports a package-specific failure, that named package receives a red error icon and tint with the Homebrew message available as a tooltip, even when stdout and stderr arrive close together. These results describe the latest upgrade operation in the current app session and remain visible after the package refresh.

Version-level actions include:

- Make Active
- Upgrade Package
- Delete Version

Every command appends structured log entries before and after execution. During a bulk upgrade, the console dock streams meaningful Homebrew milestones such as the package currently being upgraded. Output from both command streams is delivered in order, and the app waits for queued progress before it marks the command complete, so a final unterminated line or late failure is not lost. The dock and log-state badges animate as their state changes while respecting Reduce Motion. The expanded log panel shows timestamps, severity, command details, warnings, and failures.

Some cask installers and uninstallers require administrator access. For package upgrades, reinstalls, and removals, the app supplies Homebrew with a temporary, user-only `SUDO_ASKPASS` helper that presents a native hidden-password dialog. The password passes directly to `sudo`; it is not retained in app state or written to logs, and the helper is removed when the command exits.

![HomebrewApp administrator password prompt during a package operation.](administrator-password-prompt.png)

![Expanded log panel showing the refreshed package workflow, color-coded state badges, and console summary.](package-logs.png)

## Command Mapping

On macOS, `HomebrewCLIService` maps app actions to Homebrew commands. Custom installs and allowed Command Runner operations launch `brew` directly through `/usr/bin/env` with separate argument-vector elements rather than a shell, while preserving the app's authentication, tap-trust, logging, refresh, and installed-state checks. The service applies noninteractive Homebrew environment flags, drains stdout and stderr continuously, terminates cancelled commands, and stops commands that exceed the timeout.

## Related Types

- ``PackageDetailView``
- ``PackageAction``
- ``PackageVersionAction``
- ``PackageLibrary``
- ``HomebrewCLIService``
- ``PackageLogEntry``
