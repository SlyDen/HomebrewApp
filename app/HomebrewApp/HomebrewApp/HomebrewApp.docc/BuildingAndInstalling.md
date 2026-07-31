# Build and Install from Source

Build the latest HomebrewApp Release configuration and install it for local use.

## Overview

HomebrewApp requires macOS 26.5 or later, Xcode 27 beta 3 or later, and a working Homebrew installation. The repository includes a script that updates `main`, creates a clean Release build, installs the app in `/Users/sden/Applications`, and opens it.

Run the script from the repository root:

```sh
./build-and-install.sh
```

The script performs a fast-forward-only pull from `origin/main`. It stops when another branch is checked out or when Git cannot update `main` without rewriting history. This protects local commits and avoids silently changing branches.

If HomebrewApp is already running, the script asks before closing it and replacing the installed copy. It stages the new app before replacement and restores the previous copy if installation fails.

> Note: The installed app is unsigned and intended for local use on the Mac that built it. Distributing HomebrewApp to other Macs requires Developer ID signing and notarization.

## Build Without Installing

To create a command-line build without updating the repository or installing the result, run:

```sh
xcodebuild build \
  -project app/HomebrewApp/HomebrewApp.xcodeproj \
  -scheme HomebrewApp \
  -destination 'platform=macOS' \
  CODE_SIGNING_ALLOWED=NO
```

This leaves the build product in Xcode's Derived Data directory and does not replace an installed copy of HomebrewApp.
