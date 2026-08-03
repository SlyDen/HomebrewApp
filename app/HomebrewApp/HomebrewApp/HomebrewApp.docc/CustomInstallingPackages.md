# Custom Installs and Command Runner

Install one Homebrew formula or cask with optional, validated parameters.

## Overview

HomebrewApp provides two sidebar workflows for direct Homebrew operations:

- **Custom Install** is a guided form for a package identity, package type, and optional install flags.
- **Command Runner** provides a native command picker for package operations, Homebrew maintenance, missing-dependency checks, environment diagnostics, and vulnerability checks. It does not execute arbitrary commands or scripts.

Both destinations use ``HomebrewCommand`` and the same ``PackageLibrary`` operation as the default Discover install action. The workflow preserves administrator authentication, the tap-trust preference, structured logs, installed-state checks, and applicable package refreshes.

## Build an Install Command

Enter a short package identity such as `wget` or a fully qualified third-party identity such as `darrylmorley/whatcable/whatcable`. Choose **Formula** or **Cask** so the preview includes the matching `--formula` or `--cask` argument.

![Custom Install showing a fully qualified formula, validated install options, and the generated Homebrew command preview.](custom-install.png)

Extra parameters are Homebrew install options, for example:

```text
--HEAD --build-from-source
```

An option with a value uses one argv element:

```text
--appdir="/Applications/Developer Tools"
```

HomebrewApp tokenizes quoted values but never evaluates the field as a shell command. Every extra argument must begin with `-`; positional values, a second package target, `--formula`, `--cask`, command chaining, redirects, command substitution, and control characters are rejected. The package type controls the reserved type option.

The command preview makes the exact Homebrew arguments visible before execution. Homebrew runs directly through `/usr/bin/env` rather than a shell command string.

## Choose a Supported Command

Command Runner exposes only the following operations:

- **Install Package**, **Package Info**, **Upgrade Package**, and **Uninstall Package** require one package identity and explicit Formula or Cask type.
- **Missing Dependencies** runs `brew missing` for all installed formulae and casks.
- **Homebrew Doctor** runs `brew doctor` to diagnose the Homebrew environment.
- **Security Vulnerabilities** runs `brew vulns` for all installed formulae.
- **Update Homebrew** runs `brew update` without a package.
- **Cleanup** runs `brew cleanup` without a package.

![Command Runner showing an allowed package upgrade with native fields and the generated Homebrew command preview.](command-runner.png)

Extra parameters appear only for package-scoped commands. Missing-dependency, doctor, vulnerability, update, and cleanup commands use fixed argument vectors. Successful install, upgrade, cleanup, and uninstall operations refresh installed package state; read-only commands retain their streamed output without an unnecessary package refresh.

## Follow or Cancel a Command

Choose the selected command’s run action to start the shared operation. The output section streams non-empty stdout and stderr lines, keeps the latest 500 lines, and reports running, completed, cancelled, or failed state. Choose **Cancel** while the operation is active to terminate the Homebrew process.

After a successful install, `PackageLibrary` refreshes the installed package snapshot and SwiftData cache. The default Discover **Install** action remains unchanged; its adjacent chevron opens the same options form for the selected fully qualified package.

## Related Types

- ``CustomInstallView``
- ``CommandRunnerView``
- ``FormulaInstallOptionsView``
- ``HomebrewCommandFormView``
- ``HomebrewCommand``
- ``HomebrewInstallCommand``
- ``PackageLibrary``
- ``HomebrewCLIService``
