# Browsing Packages

Find installed Homebrew formulae and casks quickly.

## Overview

The package browser opens as a two-column SwiftUI split view. The sidebar lists installed packages, while the detail column keeps the selected package visible for inspection and actions.

![Package browser with an untrusted tap package selected and its Trust Tap action visible.](package-browser.png)

`PackageListView` shows cached packages immediately when SwiftData has a previous refresh available. If the cache is empty and the Homebrew provider is enabled, `PackageLibrary` starts a live refresh with `brew update`, `brew outdated --json=v2`, and `brew info --json=v2 --installed`.

When a refresh or filter change temporarily leaves the sidebar without package rows, the browser shows an animated progress indicator and the current Homebrew operation until the new package snapshot is ready.

The main window opens at a comfortable ideal size, supports a smaller tested minimum size, and remains freely resizable above that minimum. Long command-progress messages truncate in the console dock instead of increasing the window's minimum width.

![Installed package browser with the untrusted-tap filter active and warning badges on matching packages.](package-filter.png)

The browser supports:

- Search across package names and summaries.
- A visible Filters menu with an active-filter count and one-click reset.
- Filtering by formula or cask.
- An **Outdated Packages** filter that runs `brew update` before `brew outdated --json=v2`, matching the fresh default package set considered by `brew upgrade`.
- A multiple-versions filter for packages that need cleanup or version review.
- Filters for all results of the latest upgrade, successful upgrades, warnings, or errors.
- A **From Untrusted Taps** filter for packages contributed by taps that have not received whole-tap trust.
- Selection repair when filters or refreshes change the visible package list.
- An animated loading state when Homebrew is refreshing an otherwise empty package list.
- Provider-aware empty states when Homebrew is disabled.

When an upgrade produces package results, the browser clears the search and selects **All Upgrade Results** in the Filters menu. This replaces other filters so you can see every package from the latest run, including packages that are now up to date. Choose **Clear Filters** to return to the full list. The result badges stay on their rows until the next upgrade or the end of the app session.

Packages contributed by an untrusted tap show an orange warning badge with the tap name in its help text. Select one to review its normal package details and choose **Trust Tap…** in Actions when you intend to trust the entire source. The confirmation explains that whole-tap trust applies to every current and future formula, cask, and external command in that tap.

The Tap Trust panel provides the reverse path into this browser. Expand a tap's package list and choose the arrow-labeled name of an installed formula or cask to close the panel, switch to **Installed**, and select that package's detail view. Package names that are available from a tap but are not installed remain informational text.

## Data Flow

`PackageLibrary` owns the observable list state and publishes `filteredPackages` to the view. Enabling the outdated-only filter starts a live refresh rather than relying only on cached state. The user-triggered refresh runs `brew update`, then `HomebrewServicing` obtains the default upgrade set from `brew outdated --json=v2` and enriches it with `brew info --json=v2 --installed`. The resulting `InstalledPackageDTO` snapshots are persisted as `BrewPackage` and `BrewVersion` records for fast startup on the next launch.

## Related Types

- ``PackageListView``
- ``PackageLibrary``
- ``InstalledPackageDTO``
- ``ManagedPackageKind``
- ``BrewPackage``
- ``BrewVersion``
