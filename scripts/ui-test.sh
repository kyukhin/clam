#!/bin/bash
# Runs the UI tests of the app on a simulator and exits as `xcodebuild` does. It prints the
# version of the selected Xcode first. Derived data and the result bundle go under DerivedData/ in
# the root of the tree it runs in; git ignores that folder.
#
# Before the run the script boots the simulator and waits for it, so that the run does not start
# on a simulator that SpringBoard still refuses to open an app on ("Busy", seen on a Mac). The
# boot and the wait are best effort: `xcodebuild` boots a simulator by itself, and `simctl` has
# crashed in the wait on a GitHub runner (an exception inside CoreSimulator, "devicePair"). A
# failure of either is a warning, and the run goes on.
#
# The script shuts down a simulator that was shut down before the run, on every way out: the end
# of the run, a failure, an interrupt, a termination. The exit status is that of `xcodebuild`.
# A simulator that was booted before the run is never shut down by it.
#
# Spec: docs/specs/E-01-project-skeleton.md, "Commands".
set -u

root="$(cd "$(dirname "$0")/.." && pwd)" || exit 2
output="$root/DerivedData"

xcodebuild -version || exit 2

simulator="$("$root/scripts/pick-simulator.sh")" || exit 2
echo "Simulator: $simulator"

# `xcodebuild` refuses a result bundle path that exists.
mkdir -p "$output" || exit 2
rm -rf "$output/Clam-ui-tests.xcresult" || exit 2

# The script owns the simulator when it was shut down before the run: whoever boots it during
# the run, this script or `xcodebuild`, the script shuts it down at the end. When the list of
# booted simulators cannot be read, the script owns it only if its own `simctl boot` succeeded
# (that command fails on a simulator that is booted already). A simulator that was booted before
# the run is never owned. The exit status of the script is the one the shell had on the way in.
owned=no
shut_down_what_the_script_owns() {
  if [ "$owned" = yes ]; then
    owned=no
    xcrun simctl shutdown "$simulator" >/dev/null 2>&1
  fi
}
trap shut_down_what_the_script_owns EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

if booted_now="$(xcrun simctl list devices booted)"; then
  if ! grep -q "$simulator" <<<"$booted_now"; then
    owned=yes
  fi
else
  echo "ui-test.sh: warning: could not list the booted simulators" >&2
fi

if xcrun simctl boot "$simulator"; then
  owned=yes
else
  echo "ui-test.sh: warning: simctl boot failed (it does on a booted simulator); going on" >&2
fi

ready=no
for attempt in 1 2 3; do
  if xcrun simctl bootstatus "$simulator" -b >/dev/null; then
    ready=yes
    break
  fi
  echo "ui-test.sh: warning: simctl bootstatus failed (attempt $attempt of 3)" >&2
done
if [ "$ready" = no ]; then
  echo "ui-test.sh: warning: not waiting for the simulator any longer; xcodebuild boots it" >&2
fi

cd "$root" || exit 2
xcodebuild test \
  -project Clam.xcodeproj \
  -scheme Clam \
  -destination "platform=iOS Simulator,id=$simulator" \
  -derivedDataPath "$output/Clam" \
  -resultBundlePath "$output/Clam-ui-tests.xcresult"
exit $?
