#!/bin/bash

set -euo pipefail

if [[ "$(uname -s)" != "Darwin" ]]; then
	echo "Error: this build must run on macOS." >&2
	exit 1
fi

if [[ "$(uname -m)" != "arm64" ]]; then
	echo "Error: this build must run on an Apple Silicon macOS host." >&2
	exit 1
fi

root_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$root_dir"

mkdir -p build/Release

xcodebuild -resolvePackageDependencies \
	-project wenigwarden.xcodeproj \
	-scheme wenigwarden

xcodebuild \
	-project wenigwarden.xcodeproj \
	-scheme wenigwarden \
	-configuration Release \
	-destination "platform=macOS,arch=arm64" \
	ARCHS=arm64 \
	ONLY_ACTIVE_ARCH=NO \
	CODE_SIGN_IDENTITY="-" \
	CODE_SIGNING_REQUIRED=NO \
	CODE_SIGNING_ALLOWED=NO \
	CONFIGURATION_BUILD_DIR="$root_dir/build/Release"

app="$root_dir/build/Release/Wenigwarden.app"
test -d "$app"

codesign --force --deep --sign - "$app"

version="$(
	xcodebuild -showBuildSettings \
		-project wenigwarden.xcodeproj \
		-scheme wenigwarden \
		-configuration Release |
		awk '/MARKETING_VERSION =/{print $3; exit}'
)"

dmg="$root_dir/build/Release/wenigwarden-$version-arm64.dmg"
zip="$root_dir/build/Release/wenigwarden-$version-arm64.zip"

rm -f "$dmg" "$zip"

hdiutil create \
	-volname "Wenigwarden" \
	-srcfolder "$app" \
	-ov \
	-format UDZO \
	"$dmg"

ditto -c -k --sequesterRsrc --keepParent "$app" "$zip"
