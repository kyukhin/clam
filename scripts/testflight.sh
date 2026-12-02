#!/bin/bash
# `make testflight`: the plan of a delivery to TestFlight, and with a confirmed snapshot id the
# delivery itself. The Makefile passes the value of CONFIRM as the one argument and nothing else.
#
# Without an argument it prints the plan and builds nothing but the check tool: the branch, the
# commit of HEAD, the files that differ from it (as `git status --short` lists them), and the
# report of `clam-checks release-guard`, which is the snapshot id and one line for each of the
# last three conditions of a delivery. It exits with 0 also when a condition does not hold, and
# with 2 when the release guard cannot tell. It makes no copy and no archive, and it leaves the
# working tree and its index as they were.
#
# With the id it delivers, in five steps, and stops at the first failure with a line that names
# the step:
#   1. the release guard, `clam-checks release-guard <id>`: only exit 0 with no output passes.
#      Then this script reads Config/Local.xcconfig itself, by the rule of the guard;
#   2. a clean copy (scripts/clean-copy.sh), which must have the confirmed id, and `make check`
#      in it, with the reduced environment of scripts/clean-check.sh;
#   3. a Release archive for any iOS device, built in the copy, signed manually as
#      Config/Release.xcconfig says, with the UTC time as the build number (yyyyMMddHHmm), into
#      ~/Library/Developer/Xcode/Archives/. The values of Config/Local.xcconfig are build
#      settings on the command line; the file itself does not enter the copy;
#   4. the upload: `xcodebuild -exportArchive` with export options written into the copy (App
#      Store Connect, upload, manual signing, the profile for the bundle id, the team, the build
#      number as set, internal TestFlight testing only) and the App Store Connect API key named
#      by its path, its id and its issuer id;
#   5. the build number, the commit and the snapshot id are printed and the copy is removed.
# After a failure in steps 2 to 4 the copy stays, and its path is the last line printed.
#
# The key file is named by its path, as the value of -authenticationKeyPath, and by nothing
# else: this script never opens, copies or prints it; only `xcodebuild` reads it. This script
# prints no value of Config/Local.xcconfig, and it does not trace its commands. No password,
# key or token is an argument or an environment variable of it.
#
# Only the dispatcher runs it with an id, on kyukhin's word for that one build (CLAUDE.md,
# "TestFlight delivery").
#
# Spec: docs/specs/E-01-project-skeleton.md, "Getting a build into TestFlight", "TestFlight
# delivery" and "Secrets and signing material".
set -u

# Byte-wise patterns and `tr` ranges for the reading of the settings file.
export LC_ALL=C

# The environment of a hook or of another git command must not steer the release guard and the
# clean copy to two different repositories: both inherit what is left here.
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_OBJECT_DIRECTORY GIT_ALTERNATE_OBJECT_DIRECTORIES \
  GIT_COMMON_DIR

fail() {
  echo "testflight.sh: $*" >&2
  exit 2
}

if [ "$#" -gt 1 ]; then
  echo "usage: scripts/testflight.sh [<snapshot id>]" >&2
  exit 2
fi

root="$(cd "$(dirname "$0")/.." && pwd -P)" || exit 2
cd "$root" || exit 2

top="$(git rev-parse --show-toplevel)" || fail "not inside a git working tree"
[ "$(cd "$top" && pwd -P)" = "$root" ] || fail "scripts/ is not in the root of a git working tree"

# The check tool, built with the flags of `make lint`, so that both share one build. SwiftPM
# leaves folders in its temporary folder, so it gets one of its own, removed after the build.
tool=""
build_tool() {
  local bin scratch status=0
  scratch="$(mktemp -d "${TMPDIR:-/tmp}/clam-testflight-swift.XXXXXX")" || return 1
  TMPDIR="$scratch" swift build --package-path Tools/ClamChecks -Xswiftc -warnings-as-errors \
    --product clam-checks >&2 || status=1
  if [ "$status" -eq 0 ]; then
    bin="$(TMPDIR="$scratch" swift build --package-path Tools/ClamChecks \
      -Xswiftc -warnings-as-errors --show-bin-path)" || status=1
  fi
  case "$scratch" in
  */clam-testflight-swift.*) rm -rf "$scratch" ;;
  esac
  [ "$status" -eq 0 ] || return 1
  tool="$bin/clam-checks"
  [ -x "$tool" ]
}

# The commit of HEAD, or a note when the branch has none yet.
head_commit() {
  git rev-parse --verify -q 'HEAD^{commit}' || echo "none (the branch has no commit yet)"
}

# --- The plan -----------------------------------------------------------------------------------

plan() {
  local branch commit files report status
  branch="$(git symbolic-ref --short -q HEAD)" || branch="none (HEAD is detached)"
  commit="$(head_commit)"
  # --no-optional-locks: `git status` does not write a refreshed index back.
  files="$(git --no-optional-locks status --short --untracked-files=all)" ||
    fail "git status failed"
  build_tool || fail "the check tool could not be built"

  echo "Branch: $branch"
  echo "Commit: $commit"
  echo "Files that differ from the commit:"
  if [ -n "$files" ]; then
    printf '%s\n' "$files" | sed 's/^/  /'
  else
    echo "  none"
  fi
  report="$("$tool" release-guard)"
  status=$?
  if [ -n "$report" ]; then
    printf '%s\n' "$report"
  fi
  if [ "$status" -ne 0 ]; then
    fail "the release guard could not tell every condition (exit $status); see the lines above"
  fi
  echo "Nothing of the app was built or uploaded; only the check tool was built."
}

# --- The settings -------------------------------------------------------------------------------

# Config/Local.xcconfig, read by the rule of the release guard (spec E-01, "TestFlight delivery",
# the paragraph of the release guard). The file is never sourced or evaluated: every line is
# text. A line is about a key when, after blanks, it starts with the key and then a blank, `=`,
# `[` or nothing; a line that starts with `//` after blanks is a comment. A key has to be on
# exactly one line of the form `KEY = value`, with a value that is not empty once the blanks
# around it are cut, with no control character but the tab in the line, and with no `$(`, `${`
# or `//` in the value. The four keys of a delivery are required; CLAM_BUNDLE_ID is read by the
# same rule when the file has a line about it, and without one the default of
# Config/Base.xcconfig holds. No reason holds a value.
settings_keys=(CLAM_TEAM_ID CLAM_RELEASE_PROFILE CLAM_ASC_KEY_ID CLAM_ASC_ISSUER_ID CLAM_BUNDLE_ID)
settings_values=("" "" "" "" "")
settings_given=(no no no no no)
settings_reasons=()
blank=$' \t'
judged=""

trim_leading_blanks() {
  printf '%s' "${1#"${1%%[!$blank]*}"}"
}

trim_blanks() {
  local text
  text="$(trim_leading_blanks "$1")"
  printf '%s' "${text%"${text##*[!$blank]}"}"
}

has_control_character() {
  # What is left once the tab, the printable ASCII and every byte from 0x80 up are deleted.
  [ -n "$(printf '%s' "$1" | tr -d '\t\040-\176\200-\377')" ]
}

# Judges the one line of a key: sets `judged` to the value, or adds the reason and returns 1.
judge_line() {
  local key="$1" line="$2" after value
  judged=""
  if has_control_character "$line"; then
    settings_reasons+=("the line of $key holds a control character")
    return 1
  fi
  after="$(trim_leading_blanks "$line")"
  after="$(trim_leading_blanks "${after:${#key}}")"
  case "$after" in
  "["*)
    settings_reasons+=("$key has a condition in brackets")
    return 1
    ;;
  "="*) ;;
  *)
    settings_reasons+=("$key is not written as KEY = value")
    return 1
    ;;
  esac
  value="$(trim_blanks "${after:1}")"
  if [ -z "$value" ]; then
    settings_reasons+=("$key has no value")
    return 1
  fi
  case "$value" in
  *'$('* | *'${'*)
    settings_reasons+=("$key refers to another setting with \$(...) or \${...}")
    return 1
    ;;
  *//*)
    settings_reasons+=("$key has a // comment after its value")
    return 1
    ;;
  esac
  judged="$value"
}

read_settings() {
  local file="$root/Config/Local.xcconfig"
  local counts=(0 0 0 0 0) lines=("" "" "" "" "")
  local line stripped key next i
  if [ -L "$file" ]; then
    settings_reasons+=("it is a symbolic link; put the file itself there")
    return
  fi
  if [ ! -e "$file" ]; then
    settings_reasons+=("the file does not exist; copy Config/Local.xcconfig.example to it and \
fill in the four values")
    return
  fi
  if [ ! -f "$file" ]; then
    settings_reasons+=("it is not a regular file")
    return
  fi
  # bash drops a NUL byte when it reads a line, so a file that holds one is refused whole.
  if ! tr -d '\000' <"$file" | cmp -s - "$file"; then
    settings_reasons+=("the file holds a NUL byte")
    return
  fi
  while IFS= read -r line || [ -n "$line" ]; do
    stripped="$(trim_leading_blanks "$line")"
    case "$stripped" in
    //*) continue ;;
    esac
    for i in 0 1 2 3 4; do
      key="${settings_keys[$i]}"
      [ "${stripped:0:${#key}}" = "$key" ] || continue
      next="${stripped:${#key}:1}"
      case "$next" in
      "" | " " | $'\t' | "=" | "[") ;;
      *) continue ;;
      esac
      counts[$i]=$((counts[i] + 1))
      lines[$i]="$line"
    done
  done <"$file"

  for i in 0 1 2 3 4; do
    key="${settings_keys[$i]}"
    if [ "${counts[$i]}" -eq 0 ]; then
      [ "$key" = CLAM_BUNDLE_ID ] || settings_reasons+=("$key is missing")
      continue
    fi
    if [ "${counts[$i]}" -gt 1 ]; then
      settings_reasons+=("$key is written on ${counts[$i]} lines")
      continue
    fi
    judge_line "$key" "${lines[$i]}" || continue
    settings_values[$i]="$judged"
    settings_given[$i]=yes
  done
  case "${settings_values[2]}" in
  */*) settings_reasons+=("CLAM_ASC_KEY_ID holds a slash, so it names no file in \
~/.appstoreconnect/private_keys") ;;
  esac
}

# A value as a build setting on the command line of `xcodebuild`, which expands `$NAME`, `$(...)`
# and `${...}` there: every `$` is doubled, so that the build reads the value as it is written.
as_build_setting() {
  printf '%s=%s' "$1" "${2//\$/\$\$}"
}

# --- The delivery -------------------------------------------------------------------------------

copy=""
keep_copy=no
step_number=0
step_name=""

# The path of a kept copy is the last line of a run that failed after the copy was made.
on_exit() {
  if [ "$keep_copy" = yes ] && [ -n "$copy" ]; then
    echo "testflight.sh: the clean copy is kept:" >&2
    echo "$copy"
  fi
}

step() {
  step_number="$1"
  step_name="$2"
  echo "==> Step $step_number of 5: $step_name"
}

# Stops the delivery in the current step. The exit status is the second argument, or 1.
stop() {
  echo "testflight.sh: step $step_number ($step_name) failed: $1" >&2
  exit "${2:-1}"
}

deliver() {
  local confirmed="$1"
  local commit guard status made snapshot environment xcodebuild build archive_dir archive
  local team profile key_id issuer bundle key_path options shown_version shown_bundle i
  local settings=()
  commit="$(head_commit)"

  trap on_exit EXIT
  trap 'exit 130' INT
  trap 'exit 143' TERM

  # Step 1. Nothing of the app is built before the guard has passed.
  step 1 "the release guard"
  build_tool || stop "the check tool could not be built" 2
  guard="$("$tool" release-guard "$confirmed")"
  status=$?
  if [ -n "$guard" ]; then
    printf '%s\n' "$guard" >&2
  fi
  if [ "$status" -ne 0 ] || [ -n "$guard" ]; then
    [ "$status" -ne 0 ] || status=1
    stop "the release guard refused the delivery (exit $status); see the lines above" "$status"
  fi
  read_settings
  if [ "${#settings_reasons[@]}" -gt 0 ]; then
    for i in "${settings_reasons[@]}"; do
      echo "Config/Local.xcconfig: testflight.sh: $i" >&2
    done
    stop "Config/Local.xcconfig cannot be read as the release guard reads it"
  fi
  team="${settings_values[0]}"
  profile="${settings_values[1]}"
  key_id="${settings_values[2]}"
  issuer="${settings_values[3]}"
  [ -n "${HOME:-}" ] || stop "HOME is not set"
  key_path="$HOME/.appstoreconnect/private_keys/AuthKey_$key_id.p8"
  # Looked at, never opened: the guard has checked it, and it must still be a file of its own.
  if [ -L "$key_path" ] || [ ! -f "$key_path" ]; then
    stop "the key file ~/.appstoreconnect/private_keys/AuthKey_<CLAM_ASC_KEY_ID>.p8 is not \
a regular file"
  fi
  # The xcodebuild of the guard, by its path: the archive and the upload run it with the
  # reduced environment.
  xcodebuild="$(command -v xcodebuild)" || stop "xcodebuild is not on PATH" 2

  # Step 2. The copy holds the confirmed files or nothing is built.
  step 2 "the clean copy and make check in it"
  made="$("$root/scripts/clean-copy.sh")" || stop "the clean copy could not be made" 2
  {
    IFS= read -r copy
    IFS= read -r snapshot
  } <<<"$made"
  if [ -z "${copy:-}" ] || [ -z "${snapshot:-}" ] || [ ! -d "$copy" ]; then
    copy=""
    stop "clean-copy.sh did not print a folder and a snapshot id" 2
  fi
  keep_copy=yes
  echo "Clean copy: $copy"
  echo "Snapshot id: $snapshot"
  if [ "$snapshot" != "$confirmed" ]; then
    stop "the snapshot id of the copy is not the confirmed id: a file changed after the plan"
  fi
  if [ -e "$copy/Config/Local.xcconfig" ] || [ -L "$copy/Config/Local.xcconfig" ]; then
    stop "Config/Local.xcconfig is in the copy; it must stay out of it"
  fi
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
  [ "$status" -eq 0 ] || stop "make check failed in the copy (exit $status)" "$status"

  # Step 3. The values of Config/Local.xcconfig are build settings; the file is not handed in.
  step 3 "the Release archive"
  build="$(date -u +%Y%m%d%H%M)" || stop "date failed"
  case "$build" in
  [0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9][0-9]) ;;
  *) stop "the UTC time is not a build number of the form yyyyMMddHHmm" ;;
  esac
  archive_dir="$HOME/Library/Developer/Xcode/Archives/${build:0:4}-${build:4:2}-${build:6:2}"
  archive="$archive_dir/Clam $build.xcarchive"
  if [ -e "$archive" ] || [ -L "$archive" ]; then
    stop "an archive with the build number $build exists already: $archive"
  fi
  mkdir -p "$archive_dir" || stop "cannot make $archive_dir"
  settings=("$(as_build_setting CURRENT_PROJECT_VERSION "$build")")
  for i in 0 1 2 3 4; do
    if [ "${settings_given[$i]}" = yes ]; then
      settings+=("$(as_build_setting "${settings_keys[$i]}" "${settings_values[$i]}")")
    fi
  done
  echo "Build number: $build"
  (cd "$copy" && /usr/bin/env -i "${environment[@]}" "$xcodebuild" archive \
    -project Clam.xcodeproj \
    -scheme Clam \
    -configuration Release \
    -destination "generic/platform=iOS" \
    -derivedDataPath "$copy/DerivedData/Clam-delivery" \
    -archivePath "$archive" \
    "${settings[@]}")
  status=$?
  [ "$status" -eq 0 ] || stop "xcodebuild archive failed (exit $status)" "$status"
  echo "Archive: $archive"
  shown_version="$(plutil -extract ApplicationProperties.CFBundleVersion raw -o - \
    "$archive/Info.plist")" || stop "the archive has no build number"
  [ "$shown_version" = "$build" ] ||
    stop "the archive has the build number $shown_version, not $build"
  shown_bundle="$(plutil -extract ApplicationProperties.CFBundleIdentifier raw -o - \
    "$archive/Info.plist")" || stop "the archive has no bundle id"
  case "$shown_bundle" in
  "" | *[!A-Za-z0-9.-]*) stop "the bundle id of the archive is not made of letters, digits, \
hyphens and periods" ;;
  esac
  bundle="$shown_bundle"

  # Step 4. The last step: a failure before it sends nothing to Apple.
  step 4 "the upload to TestFlight"
  options="$copy/DerivedData/ExportOptions.plist"
  mkdir -p "$copy/DerivedData" || stop "cannot make $copy/DerivedData"
  rm -f "$options" || stop "cannot remove an old $options"
  # plutil takes every value as one argument, so no value is quoted by hand; a period in a key
  # of a key path is escaped with a backslash.
  {
    plutil -create xml1 "$options" &&
      plutil -insert method -string app-store-connect "$options" &&
      plutil -insert destination -string upload "$options" &&
      plutil -insert signingStyle -string manual "$options" &&
      plutil -insert teamID -string "$team" "$options" &&
      plutil -insert provisioningProfiles -dictionary "$options" &&
      plutil -insert "provisioningProfiles.${bundle//./\\.}" -string "$profile" "$options" &&
      plutil -insert manageAppVersionAndBuildNumber -bool NO "$options" &&
      plutil -insert testFlightInternalTestingOnly -bool YES "$options"
  } >/dev/null || stop "the export options could not be written"
  [ "$(plutil -extract teamID raw -o - "$options")" = "$team" ] &&
    [ "$(/usr/libexec/PlistBuddy -c "Print :provisioningProfiles:$bundle" "$options")" = \
      "$profile" ] ||
    stop "the export options do not hold the team and the profile as written"
  (cd "$copy" && /usr/bin/env -i "${environment[@]}" "$xcodebuild" -exportArchive \
    -archivePath "$archive" \
    -exportOptionsPlist "$options" \
    -exportPath "$copy/DerivedData/Clam-export" \
    -authenticationKeyPath "$key_path" \
    -authenticationKeyID "$key_id" \
    -authenticationKeyIssuerID "$issuer")
  status=$?
  [ "$status" -eq 0 ] || stop "xcodebuild -exportArchive failed (exit $status)" "$status"

  # Step 5.
  step 5 "the end"
  echo "Build number: $build"
  echo "Commit: $commit"
  echo "Snapshot id: $snapshot"
  echo "Archive: $archive"
  keep_copy=no
  case "$copy" in
  */clam-clean-copy.*) rm -rf "$copy" ;;
  *) echo "testflight.sh: not removing $copy: it is not a folder of clean-copy.sh" >&2 ;;
  esac
  echo "Uploaded to TestFlight for internal testing; it appears there when Apple has processed it."
}

if [ "$#" -eq 0 ]; then
  plan
  exit 0
fi
deliver "$1"
