# ``HomebrewApp``

Manage installed Homebrew packages from a native SwiftUI app.

@Metadata {
    @DisplayName("HomebrewApp")
}

## Overview

HomebrewApp is a macOS package browser for Homebrew installations. It loads cached package data from SwiftData for quick startup, refreshes live package information through the Homebrew command-line tool, and exposes package maintenance actions from a split-view interface.

![HomebrewApp package browser showing an installed package from an untrusted tap, its Trust Tap action, and the console dock.](package-browser.png)

Use HomebrewApp to:

- Browse installed formulae and casks with searchable names, summaries, version counts, package categories, and an outdated-only filter.
- Search the public formula and cask registries together with packages from installed taps.
- Install type-qualified tapped packages, including fully qualified third-party casks.
- Run a guided custom install, or choose allowed package, maintenance, diagnostic, and vulnerability-check operations in Command Runner.
- Preview validated arguments, follow live output and results, and cancel an active custom command.
- Add extra install options for a selected Discover result through the **Install with options…** menu.
- List, add, refresh, and remove Homebrew taps, and manage whole-tap trust with search, status filters, and expandable formula and cask lists.
- Follow an installed package link from Tap Trust directly to its package details.
- Inspect package details including homepage links, install dates, identifiers, installed versions, formula dependencies, and installed dependents.
- Follow an installed dependency or dependent directly to that formula's package information.
- Mark and filter installed packages contributed by untrusted taps, then trust the tap from the selected package's actions.
- Run package actions such as upgrade, reinstall, force reinstall, delete, make active, and version-specific delete.
- Upgrade every outdated, unpinned package at once, with optional cleanup enabled by default.
- Review per-package success and failure badges from the latest upgrade, then filter the package list by result.
- Watch ordered refresh and package-operation progress in a color-coded console panel through the final command message.
- Resize the main window without transient command output changing its minimum size.
- Export the current package inventory as formatted JSON.
- Tune app appearance and active package providers from the macOS Settings window.

## Topics

### App Experience

- <doc:BuildingAndInstalling>
- <doc:BrowsingPackages>
- <doc:DiscoveringFormulae>
- <doc:CustomInstallingPackages>
- <doc:ManagingPackages>
- <doc:SettingsAndExport>

### Core App Types

- ``HomebrewAppApp``
- ``ContentView``
- ``PackageListView``
- ``PackageDetailView``
- ``FormulaRegistryView``
- ``RegistryInstallButton``
- ``CustomInstallView``
- ``CommandRunnerView``
- ``TapManagementView``
- ``TapTrustManagementView``
- ``AppSettingsView``

### Package State

- ``PackageLibrary``
- ``FormulaRegistryStore``
- ``HomebrewTap``
- ``InstalledPackageDTO``
- ``InstalledFormulaDependent``
- ``InstalledVersionDTO``
- ``ManagedPackageKind``
- ``PackageLogEntry``
- ``PackageLogLevel``

### Services and Persistence

- ``HomebrewServicing``
- ``HomebrewInstallCommand``
- ``HomebrewServiceFactory``
- ``HomebrewCLIService``
- ``MockHomebrewService``
- ``BrewPackage``
- ``BrewVersion``
- ``PackageExportDocument``
