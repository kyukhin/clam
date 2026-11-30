#!/bin/bash
# Runs the unit tests of every module of Packages/ClamKit on a simulator and exits as
# `xcodebuild` does. It prints the version of the selected Xcode first. Derived data and the
# result bundle go under DerivedData/ in the root of the tree it runs in; git ignores that folder.
#
# Spec: docs/specs/E-01-project-skeleton.md, "Commands".
set -u

root="$(cd "$(dirname "$0")/.." && pwd)" || exit 2
package="$root/Packages/ClamKit"
output="$root/DerivedData"

xcodebuild -version || exit 2

simulator="$("$root/scripts/pick-simulator.sh")" || exit 2
echo "Simulator: $simulator"

# `xcodebuild` refuses a result bundle path that exists.
mkdir -p "$output" || exit 2
rm -rf "$output/ClamKit-tests.xcresult" || exit 2

cd "$package" || exit 2
# The scheme `ClamKit-Package` that SwiftPM makes holds the test targets of every module.
exec xcodebuild test \
  -scheme ClamKit-Package \
  -destination "platform=iOS Simulator,id=$simulator" \
  -derivedDataPath "$output/ClamKit" \
  -resultBundlePath "$output/ClamKit-tests.xcresult"
