# Changelog

Notable HomebrewApp changes are documented here. Release tags use the calendar-based app version.

## 2026.12 - 2026-12-22

### Added

- After an individual or bulk upgrade, the package list automatically shows all results from that run. The app clears the search and other filters so newly updated packages stay visible.
- Use **Filters** to review successful upgrades, warnings, or errors separately. Choose **Clear Filters** to return to the full package list.
- Hover over an orange warning or red error badge to read Homebrew’s message. Errors take precedence when a package has both.

## 2026.8.3 - 2026-08-21

### Added

- Show an animated package-list loading state with the current Homebrew operation instead of an empty sidebar while refresh results are pending.

### Fixed

- Run `brew update` before refreshing outdated-package state with `brew outdated --json=v2` when the filter is enabled or the user requests a package refresh.
- Match the same default formula and cask set considered by zero-argument `brew upgrade`, including tap-qualified formula names.

## 2026.8.2 - 2026-08-20

### Added

- Filter the installed package list to formulae and casks that Homebrew currently reports as outdated.
- Combine the outdated-only filter with package type, multiple-version, tap-trust, latest-upgrade-result, and search filters.
- Include the outdated-only filter in the active filter count and reset it through **Clear Filters**.

### Data and caching

- Decode Homebrew's outdated state for both installed formulae and casks.
- Retain outdated state in the SwiftData package cache and formatted JSON export.

### Documentation

- Document the outdated-package filter in the README, DocC overview, browsing guide, package-management guide, and export guide.

### Validation

- Cover formula and cask decoding, filter composition and clearing, cache persistence, and disk-usage enrichment with focused unit tests.
- Verify the filter menu, selected state, and active filter count in the running macOS app.

## 2026.8.1 - 2026-08-03

### Added

- Show runtime and build-only dependencies for installed formulae in the package information panel.
- Navigate from an installed dependency to that formula's package information.
- Show installed formulae that depend on the current formula, including build-only relationships.
- Navigate from an installed dependent back to its package information.
- Retain formula dependency metadata in the local package cache for immediate startup display.

### Documentation

- Document formula dependency and reverse-dependent navigation in the README and DocC guide.
- Add package-information screenshots for dependencies and installed dependents.

### Validation

- Cover Homebrew JSON decoding, cache persistence, package-size accounting, dependency navigation, and reverse-dependent indexing with unit tests.
- Verify both dependency and dependent navigation against installed Homebrew formulae in the running macOS app.

## 2026.8 - 2026-08-02

- Expanded Homebrew 6 tap-trust management with package lists, trust-state filters, installed-package navigation, warning badges, and package-level trust actions.
- Refreshed the README, DocC guidance, and package/tap-trust screenshots.

See the [2026.8 release](https://github.com/SlyDen/HomebrewApp/releases/tag/2026.8) for complete notes.
