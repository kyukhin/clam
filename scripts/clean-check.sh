#!/bin/bash
# Runs `make check` on a clean copy of the working tree (scripts/clean-copy.sh makes the copy).
# It prints the path of the copy and the snapshot id first, then runs the checks in the copy with
# an environment reduced to HOME, USER, TMPDIR, DEVELOPER_DIR (only when it is set) and
# PATH=/usr/bin:/bin:/usr/sbin:/sbin, so that nothing from the shell of the user and no tool
# outside macOS and Xcode reaches them.
#
# The exit status is that of `make check`. After a success the folder of the copy is removed.
# After a failure it stays, and the last line this script prints is its path. A run that is
# interrupted may leave its folder under $TMPDIR.
#
# Spec: docs/specs/E-01-project-skeleton.md, "The clean copy".
set -u

root="$(cd "$(dirname "$0")/.." && pwd)" || exit 2

: "${HOME:?clean-check.sh: HOME is not set}"

made="$("$root/scripts/clean-copy.sh")" || {
  echo "clean-check.sh: the clean copy could not be made" >&2
  exit 2
}
{
  IFS= read -r copy
  IFS= read -r snapshot
} <<<"$made"
if [ -z "${copy:-}" ] || [ -z "${snapshot:-}" ] || [ ! -d "$copy" ]; then
  echo "clean-check.sh: clean-copy.sh did not print a folder and a snapshot id" >&2
  exit 2
fi

echo "Clean copy: $copy"
echo "Snapshot id: $snapshot"

environment=(
  "HOME=$HOME"
  "USER=${USER:-$(id -un)}"
  "TMPDIR=${TMPDIR:-/tmp}"
  "PATH=/usr/bin:/bin:/usr/sbin:/sbin"
)
if [ -n "${DEVELOPER_DIR:-}" ]; then
  environment+=("DEVELOPER_DIR=$DEVELOPER_DIR")
fi

(cd "$copy" && /usr/bin/env -i "${environment[@]}" /usr/bin/make --no-print-directory check)
status=$?

if [ "$status" -eq 0 ]; then
  # The folder is the one clean-copy.sh made, and nothing else is removed.
  case "$copy" in
  */clam-clean-copy.*) rm -rf "$copy" ;;
  *) echo "clean-check.sh: not removing $copy: it is not a folder of clean-copy.sh" >&2 ;;
  esac
  exit 0
fi

echo "clean-check.sh: make check failed in the clean copy (exit $status); the copy is kept:" >&2
echo "$copy"
exit "$status"
