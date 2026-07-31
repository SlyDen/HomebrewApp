#!/bin/zsh

set -euo pipefail

readonly project_path="app/HomebrewApp/HomebrewApp.xcodeproj"
readonly scheme="HomebrewApp"
readonly derived_data_path="/tmp/HomebrewApp-Release"
readonly built_app="$derived_data_path/Build/Products/Release/HomebrewApp.app"
readonly install_directory="/Users/sden/Applications"
readonly installed_app="$install_directory/HomebrewApp.app"

repository_root="$(git rev-parse --show-toplevel 2>/dev/null || true)"
current_directory="$(pwd -P)"

if [[ -z "$repository_root" || "$(cd "$repository_root" && pwd -P)" != "$current_directory" ]]; then
    print -u2 "Run this script from the HomebrewApp repository root."
    exit 1
fi

if [[ ! -d "$project_path" ]]; then
    print -u2 "Cannot find $project_path."
    exit 1
fi

current_branch="$(git branch --show-current)"
if [[ "$current_branch" != "main" ]]; then
    print -u2 "The current branch is '${current_branch:-detached HEAD}'. Switch to main before running this script."
    exit 1
fi

print "Updating main..."
git pull --ff-only origin main

print "Building the Release version with $(xcodebuild -version | sed -n '1p')..."
xcodebuild clean build \
    -project "$project_path" \
    -scheme "$scheme" \
    -configuration Release \
    -destination "generic/platform=macOS" \
    -derivedDataPath "$derived_data_path" \
    CODE_SIGNING_ALLOWED=NO

if [[ ! -d "$built_app" ]]; then
    print -u2 "The build completed without producing $built_app."
    exit 1
fi

if pgrep -x HomebrewApp >/dev/null; then
    print -n "HomebrewApp is running. Quit it and install the new build? [y/N] "
    read -r reply

    if [[ "$reply" != [yY] && "$reply" != [yY][eE][sS] ]]; then
        print "Installation cancelled; the completed build remains at $built_app."
        exit 0
    fi

    pkill -TERM -x HomebrewApp || true

    for _ in {1..20}; do
        if ! pgrep -x HomebrewApp >/dev/null; then
            break
        fi
        sleep 0.25
    done

    if pgrep -x HomebrewApp >/dev/null; then
        print -u2 "HomebrewApp did not quit. Close it manually, then run this script again."
        exit 1
    fi
fi

mkdir -p "$install_directory"
staging_directory="$(mktemp -d "$install_directory/.HomebrewApp-install.XXXXXX")"
readonly staging_directory
readonly staged_app="$staging_directory/HomebrewApp.app"
readonly previous_app="$staging_directory/Previous-HomebrewApp.app"

cleanup() {
    if [[ -d "$staging_directory" ]]; then
        rm -rf "$staging_directory"
    fi
}
trap cleanup EXIT

print "Installing HomebrewApp in $install_directory..."
ditto "$built_app" "$staged_app"

if [[ -e "$installed_app" ]]; then
    mv "$installed_app" "$previous_app"
fi

if ! mv "$staged_app" "$installed_app"; then
    if [[ -e "$previous_app" ]]; then
        mv "$previous_app" "$installed_app"
    fi
    print -u2 "Installation failed; the previous app was restored."
    exit 1
fi

rm -rf "$previous_app"
open "$installed_app"

print "Installed and opened $installed_app"
