#!/bin/sh
set -eu
cd "$(dirname "$0")/../.."

out="$PWD/.build/animation-checks"
xcodebuild -quiet -project PhotoBook.xcodeproj -scheme AnimationChecks \
    -configuration Debug -destination "platform=macOS,arch=$(uname -m)" \
    -derivedDataPath "$out" -onlyUsePackageVersionsFromResolvedFile build
exec "$out/Build/Products/Debug/AnimationChecks"
