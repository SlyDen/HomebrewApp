# Changelog

Notable HomebrewApp changes are documented here. Release tags use the calendar-based app version.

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
