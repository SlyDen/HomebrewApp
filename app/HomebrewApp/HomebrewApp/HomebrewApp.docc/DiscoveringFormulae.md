# Discovering Formulae, Casks, and Managing Taps

Search the public Homebrew formula and cask catalogs together with packages from taps installed on your Mac.

## Overview

Open the **Discover** tab to browse the public Homebrew formula and cask registries plus packages contributed by installed taps. Search matches package names, fully qualified names, aliases, descriptions, and tap names. Formulae use a package icon, while casks use an application-window icon. Select a result to inspect its available metadata and install it through the same authenticated Homebrew workflow used by the installed-package browser.

HomebrewApp also loads `brew tap-info --installed --json`. The `formula_names` and `cask_tokens` reported by every installed tap are merged into the searchable catalog. Package identity includes both the fully qualified name and its type, so a formula and cask with the same token remain distinct.

Tapped packages are installed with their fully qualified names. Formula actions run `brew install --formula user/repository/formula`, while cask actions run `brew install --cask user/repository/cask`. This preserves the selected tap when another source publishes a package with the same short name and lets Homebrew trust only the explicitly selected item.

The primary **Install** button keeps the one-click workflow. To change an install without leaving Discover, open its adjacent menu and choose **Install with options…**. Add flags such as `--HEAD` or `--build-from-source`, review the type-qualified command preview, then follow Homebrew output and the final result. The sheet accepts only install options; package targets, command chaining, redirects, substitutions, and type flags are rejected so the selected formula or cask remains the command target.

Discover uses the same always-visible **Console** dock as the installed-package browser. The dock summarizes live progress, the latest activity, warning and error counts, and retained logs. Expand it to inspect the complete color-coded operation history while an install or refresh is running.

For example, to install the WhatCable app entirely through HomebrewApp:

1. Open **Discover**, choose **Manage Taps**, and add `darrylmorley/whatcable`.
2. Search for `whatcable` and select the result marked as a cask.
3. Choose **Install** for the default command, or choose **Install with options…** from the adjacent chevron to add validated flags. HomebrewApp preserves `brew install --cask darrylmorley/whatcable/whatcable`, handles any administrator prompt, and refreshes the installed package list afterward.

## Manage Homebrew Taps

Choose **Manage Taps** in the Discover toolbar to open the repository manager. From there you can:

- Add a tap by entering its canonical `user/repository` name, such as `darrylmorley/whatcable`.
- Refresh the list of installed taps and their formula and cask counts.
- Remove a tap after confirming the destructive action.
- Review command progress and Homebrew errors without leaving the sheet.

Adding a tap runs `brew tap user/repository`; removing one runs `brew untap user/repository`.

### Manage Tap Trust

Choose **Manage Tap Trust** to open the dedicated trust panel. It shows official, trusted, and untrusted counts and explains Homebrew 6's explicit trust requirement for third-party taps. Official Homebrew taps are always trusted.

![Tap Trust panel showing the Homebrew 6 warning and official, trusted, and untrusted tap counts.](tap-trust-overview.png)

### Filter Taps by Trust Status

Use **Show** to select **All**, **Official**, **Trusted**, or **Untrusted**. Combine the status selection with **Search taps and packages** to narrow the list by canonical tap name or by a formula or cask name. Each row shows its current status, a clearly labeled **Show packages** control that reveals formula and cask names, and the available **Trust** or **Untrust** action.

Installed package names in the expanded formula and cask lists include a navigation arrow. Choose one to close Tap Trust, switch to **Installed**, and select that package's information and actions. Names that are available from the tap but are not installed remain visible as plain text.

![Tap Trust panel filtered to untrusted taps with an installed package navigation link expanded.](tap-trust-filtering.png)

Homebrew 6 does not grant whole-tap trust when a repository is added. The trust action runs `brew trust --tap user/repository`, while the untrust action runs `brew untrust --tap user/repository`. After a mutation succeeds, `PackageLibrary` reloads installed taps and `FormulaRegistryStore` immediately rebuilds package search results.

Whole-tap trust covers every current and future formula, cask, and external command in that repository. Prefer a fully qualified install when you only need one formula or cask because Homebrew can trust that item without trusting the entire tap. Removing whole-tap trust does not remove trust entries granted to individual items.

### Review Untrusted Packages in Installed

Installed packages contributed by untrusted taps show an orange shield warning. Its help text identifies the contributing tap. Open **Filters** and enable **From Untrusted Taps** to show only those packages; clearing filters restores the complete Installed list. Select a marked package and choose **Trust Tap…** in its Actions section to review the whole-tap warning and trust that source directly.

Tap commands inherit the **Disable tap trust checks** preference from Settings. Keep that override disabled unless you understand and trust all third-party packages being loaded. A fully qualified install can trust the selected formula or cask without enabling the broader override.

## Related Types

- ``FormulaRegistryView``
- ``FormulaRegistryStore``
- ``TapManagementView``
- ``TapTrustManagementView``
- ``HomebrewTap``
- ``PackageLibrary``
- ``HomebrewServicing``
- ``FormulaInstallOptionsView``
