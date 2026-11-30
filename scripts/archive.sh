#!/bin/bash
# Makes a Release archive of the app without signing, for any iOS device, and exits as
# `xcodebuild` does. It prints the version of the selected Xcode first. The archive and the
# derived data go under DerivedData/ in the root of the tree it runs in; git ignores that folder.
# Nothing is written into ~/Library/Developer/Xcode/Archives/: that folder is for the delivery.
#
# On a tree without Config/Local.xcconfig the archive needs no local setting. The signing
# settings of the Release configuration are present but unused: CODE_SIGNING_ALLOWED=NO.
#
# Spec: docs/specs/E-01-project-skeleton.md, "Commands".
set -u

root="$(cd "$(dirname "$0")/.." && pwd)" || exit 2
output="$root/DerivedData"

xcodebuild -version || exit 2

mkdir -p "$output" || exit 2
# `xcodebuild archive` writes into an archive that exists; an old one must not stay.
rm -rf "$output/Clam.xcarchive" || exit 2

cd "$root" || exit 2
exec xcodebuild archive \
  -project Clam.xcodeproj \
  -scheme Clam \
  -configuration Release \
  -destination "generic/platform=iOS" \
  -derivedDataPath "$output/Clam-archive" \
  -archivePath "$output/Clam.xcarchive" \
  CODE_SIGNING_ALLOWED=NO
