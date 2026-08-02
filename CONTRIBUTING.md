# Contributing to HomebrewApp

Thank you for helping improve HomebrewApp. Contributions can include bug fixes,
features, tests, documentation, and focused refactoring.

Participation in this project is governed by the
[Code of Conduct](CODE_OF_CONDUCT.md).

## Before you start

- Search the [open issues](https://github.com/SlyDen/HomebrewApp/issues) and pull
  requests to avoid duplicating work.
- Use the Bug Report form for reproducible incorrect behavior, the Feature
  Proposal form for a focused user-facing improvement, and the RFC form for an
  architectural, cross-cutting, compatibility-sensitive, or security-sensitive
  design.
- For a substantial feature, architectural change, new dependency, or change to
  a security-sensitive Homebrew workflow, open a proposal or RFC before
  implementing it. Describe the problem and proposed approach so its scope can
  be agreed first.
- Small bug fixes, tests, and documentation improvements can go directly to a
  pull request when their purpose is clear.
- Keep each contribution focused. Separate unrelated cleanup into another pull
  request.

## Reporting an issue

### Bugs

A useful bug report includes:

- A short, descriptive title.
- The HomebrewApp version or commit tested.
- The macOS, Xcode, and Homebrew versions when relevant.
- Clear steps to reproduce the problem.
- The expected and actual behavior.
- Relevant logs or screenshots, with passwords, tokens, usernames, personal
  paths, and other sensitive information removed.
- Whether the issue affects formulae, casks, a third-party tap, or a particular
  Homebrew configuration.

Before reporting an app problem, check whether the same operation succeeds with
Homebrew itself. If the behavior is caused by Homebrew rather than HomebrewApp,
report it to the appropriate Homebrew project.

### Feature requests

Explain the user problem, the workflow you want to improve, and any alternatives
you considered. Include mockups for visible interface changes when they clarify
the proposal.

### Security-sensitive reports

Do not publish credentials, administrator passwords, private package data, or
actionable vulnerability details in a public issue. Follow the private reporting
instructions in the [Security Policy](SECURITY.md).

## Set up the project

HomebrewApp is a native macOS SwiftUI application. Development requires:

- macOS 26.5 or later.
- Xcode 27 or later.
- A working [Homebrew](https://brew.sh/) installation for exercising live app
  workflows.

Fork the repository, then create a branch from the latest `main`:

```sh
git clone https://github.com/YOUR-USERNAME/HomebrewApp.git
cd HomebrewApp
git remote add upstream https://github.com/SlyDen/HomebrewApp.git
git fetch upstream
git switch -c your-short-branch-name upstream/main
```

Open `app/HomebrewApp/HomebrewApp.xcodeproj`, select the **HomebrewApp** scheme,
and run it on **My Mac**.

You can verify a command-line build without signing:

```sh
xcodebuild build \
  -project app/HomebrewApp/HomebrewApp.xcodeproj \
  -scheme HomebrewApp \
  -destination 'platform=macOS' \
  -derivedDataPath /tmp/HomebrewApp-DerivedData \
  CODE_SIGNING_ALLOWED=NO
```

The root `build-and-install.sh` script updates and installs `main` for the
maintainer's local setup. It is not part of the normal contribution workflow.

## Make changes

Read [AGENTS.md](AGENTS.md) before changing Swift or SwiftUI code. Match the
existing feature-oriented structure under `app/HomebrewApp` and follow these
project expectations:

- Use modern Swift concurrency and async/await APIs.
- Use Observation (`@Observable`) for shared state and keep UI logic testable.
- Prefer modern SwiftUI and Foundation APIs over legacy alternatives.
- Keep distinct types in distinct files and use descriptive names.
- Do not add a third-party dependency without prior maintainer agreement.
- Do not commit secrets, credentials, signing material, personal paths, build
  products, or user-specific Xcode data.
- Add or update unit tests for behavior changes. Use UI tests only when unit
  tests cannot cover the behavior.

### Preserve Homebrew command safety

HomebrewApp invokes Homebrew with direct argument arrays, not shell command
strings. Changes to package operations must:

- Continue through the shared `HomebrewServicing` and `PackageLibrary` flow.
- Keep formula and cask operations type-aware with `--formula` or `--cask` where
  applicable.
- Preserve fully qualified names for packages from third-party taps.
- Validate custom arguments and never introduce arbitrary shell evaluation,
  command chaining, or redirection.
- Avoid exposing administrator passwords or other sensitive values in app state,
  logs, errors, or tests.

### Update documentation when needed

Update `README.md` or the DocC catalog in
`app/HomebrewApp/HomebrewApp/HomebrewApp.docc` when user-visible behavior,
requirements, or workflows change. Add or replace screenshots only when the
visible interface changed, and make sure captures contain no sensitive data.

## Test your changes

Run the unit-test target:

```sh
xcodebuild test \
  -project app/HomebrewApp/HomebrewApp.xcodeproj \
  -scheme HomebrewApp \
  -destination 'platform=macOS' \
  -derivedDataPath /tmp/HomebrewApp-DerivedData \
  -only-testing:HomebrewAppTests \
  CODE_SIGNING_ALLOWED=NO
```

For changes that require UI coverage, also run:

```sh
xcodebuild test \
  -project app/HomebrewApp/HomebrewApp.xcodeproj \
  -scheme HomebrewApp \
  -destination 'platform=macOS' \
  -derivedDataPath /tmp/HomebrewApp-DerivedData \
  -only-testing:HomebrewAppUITests \
  CODE_SIGNING_ALLOWED=NO
```

When changing DocC content, verify that the documentation builds:

```sh
xcodebuild docbuild \
  -project app/HomebrewApp/HomebrewApp.xcodeproj \
  -scheme HomebrewApp \
  -destination 'generic/platform=macOS' \
  -derivedDataPath /tmp/HomebrewApp-DocC \
  CODE_SIGNING_ALLOWED=NO
```

If SwiftLint is installed, lint every changed Swift file with strict checking:

```sh
swiftlint lint --strict --no-cache path/to/ChangedFile.swift
```

Finally, check the patch for whitespace errors:

```sh
git diff --check
```

If a check cannot be run, explain why in the pull request. Do not describe an
unverified check as passing.

## Open a pull request

Push your branch to your fork and open a pull request against `main`. In the
pull request description:

- Explain the problem and the chosen solution.
- Link the related issue with a closing keyword when appropriate.
- List the build, test, lint, and documentation commands you ran and their
  results.
- Include before-and-after screenshots for visible interface changes.
- Call out security, compatibility, migration, or follow-up considerations.
- Keep generated files and unrelated changes out of the diff.

Use short, meaningful commit messages. Keep commits narrow enough to review, and
update your branch when review feedback changes the implementation. Be prepared
to add tests or documentation when reviewers identify missing coverage.

## Community expectations

Be respectful, constructive, and patient. Discuss ideas and code on their
technical merits, assume good intent, and help keep issues and reviews welcoming
to contributors of all experience levels. Harassment, personal attacks, and
discriminatory behavior are not acceptable.
