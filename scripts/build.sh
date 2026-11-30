#!/bin/bash
# Builds the app, Debug, for the iOS Simulator and exits as `xcodebuild` does. It prints the
# version of the selected Xcode first. Derived data goes under DerivedData/ in the root of the
# tree it runs in; git ignores that folder. A tree without Config/Local.xcconfig builds.
#
# Spec: docs/specs/E-01-project-skeleton.md, "Commands".
set -u

root="$(cd "$(dirname "$0")/.." && pwd)" || exit 2
output="$root/DerivedData"

xcodebuild -version || exit 2

simulator="$("$root/scripts/pick-simulator.sh")" || exit 2
echo "Simulator: $simulator"

mkdir -p "$output" || exit 2

cd "$root" || exit 2
exec xcodebuild build \
  -project Clam.xcodeproj \
  -scheme Clam \
  -configuration Debug \
  -destination "platform=iOS Simulator,id=$simulator" \
  -derivedDataPath "$output/Clam"
