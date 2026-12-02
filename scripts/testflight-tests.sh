#!/bin/bash
# The tests of scripts/testflight.sh and of the target `testflight` of the Makefile. Run by hand:
# `scripts/testflight-tests.sh`. One line per test; the exit status is 1 when a test failed.
#
# Every test runs on stand-ins made at run time under a new folder of $TMPDIR, removed at the end:
# - a git repository that holds copies of scripts/testflight.sh and scripts/clean-copy.sh of this
#   tree and a Makefile whose `check` only writes down how it was run;
# - a home with a stand-in key file, whose content is a marker and no key, and a
#   Config/Local.xcconfig in the stand-in repository with made-up values;
# - a fake `swift` and a fake `xcodebuild` first on PATH, which write down their calls; the fake
#   `xcodebuild` makes an archive folder with an Info.plist and uploads nothing;
# - the release guard is the real `clam-checks` of this tree, built first, or a fake one for the
#   answers the real one cannot be made to give.
# Nothing is signed, built for a device or uploaded. The real home, Config/Local.xcconfig of this
# tree and the folder of the App Store Connect keys are never read.
#
# Spec: docs/specs/E-01-project-skeleton.md, test plan, C10.
set -u
export LC_ALL=C

real="$(cd "$(dirname "$0")/.." && pwd -P)" || exit 2
tab=$'\t'
zeros=0000000000000000000000000000000000000000

# The real check tool, built as `make lint` builds it.
echo "Building the check tool of this tree..."
swift build --package-path "$real/Tools/ClamChecks" -Xswiftc -warnings-as-errors \
  --product clam-checks >/dev/null || exit 2
real_tool_bin="$(swift build --package-path "$real/Tools/ClamChecks" -Xswiftc -warnings-as-errors \
  --show-bin-path)" || exit 2
[ -x "$real_tool_bin/clam-checks" ] || exit 2

base_parent="${TMPDIR:-/tmp}"
base="$(mktemp -d "${base_parent%/}/clam-testflight-tests.XXXXXX")" || exit 2
base="$(cd "$base" && pwd -P)" || exit 2
cleanup() {
  case "$base" in
  */clam-testflight-tests.*) chmod -R u+rwx "$base" 2>/dev/null; rm -rf "$base" ;;
  esac
}
trap cleanup EXIT

# Made-up values; none names a real team, profile or key.
team_value="TEAMID0000"
profile_value="Example Profile"
key_id_value="KEYID00000"
issuer_value="00000000-0000-0000-0000-000000000000"
key_marker="NotAKey-Marker-5e1d"

# --- The stand-ins ------------------------------------------------------------------------------

work=""
repo=""
home=""
tmp=""
fakebin=""
key_file=""
number=0

write_settings() {
  cat >"$repo/Config/Local.xcconfig" <<EOF
// Made-up settings of a test.
CLAM_TEAM_ID = $team_value
CLAM_RELEASE_PROFILE = $profile_value
CLAM_ASC_KEY_ID = $key_id_value
CLAM_ASC_ISSUER_ID = $issuer_value
// CLAM_BUNDLE_ID = com.example.Clam
EOF
}

setup() {
  number=$((number + 1))
  work="$base/t$number"
  repo="$work/repo"
  home="$work/home"
  tmp="$work/tmp"
  fakebin="$work/bin"
  mkdir -p "$repo/scripts" "$repo/Config" "$home" "$tmp" "$fakebin" "$work/fake-tool" || exit 2

  # The repository.
  cp "$real/scripts/testflight.sh" "$real/scripts/clean-copy.sh" "$repo/scripts/" || exit 2
  printf 'Config/Local.xcconfig\nDerivedData/\n.build/\n' >"$repo/.gitignore"
  printf 'readme\n' >"$repo/README"
  printf 'gone\n' >"$repo/gone.txt"
  printf '// base\n' >"$repo/Config/Base.xcconfig"
  {
    echo "check:"
    echo "${tab}@pwd -P > '$work/check.cwd'"
    echo "${tab}@/usr/bin/env | /usr/bin/sort > '$work/check.env'"
    echo "${tab}@if [ -e Config/Local.xcconfig ]; then touch '$work/check.saw-local'; fi"
    echo "${tab}@test ! -e '$work/fail-check'"
  } >"$repo/Makefile"
  (
    cd "$repo" &&
      export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 &&
      git init -q -b master &&
      git add -A &&
      git -c user.name=Test -c user.email=test@invalid -c commit.gpgsign=false \
        commit -q -m "Stand-in"
  ) || exit 2
  write_settings

  # The home and the key file.
  mkdir -p "$home/.appstoreconnect/private_keys" || exit 2
  chmod 700 "$home/.appstoreconnect" "$home/.appstoreconnect/private_keys"
  key_file="$home/.appstoreconnect/private_keys/AuthKey_$key_id_value.p8"
  printf '%s\n' "$key_marker" >"$key_file"
  chmod 600 "$key_file"

  # The fake swift: `build` does nothing, `--show-bin-path` names the folder of the tool. Like
  # SwiftPM, it leaves a folder in its temporary folder.
  printf '%s\n' "$real_tool_bin" >"$work/tool-bin"
  cat >"$fakebin/swift" <<EOF
#!/bin/bash
echo "swift \$*" >>'$work/calls.log'
mkdir -p "\${TMPDIR:-/tmp}/TemporaryDirectory.fake"
case " \$* " in
*" --show-bin-path "*) cat '$work/tool-bin'; exit 0 ;;
esac
exit "\$(cat '$work/swift-status' 2>/dev/null || echo 0)"
EOF

  # The fake xcodebuild. It writes down each call and, for an archive, makes the folder with the
  # Info.plist that an archive has; it uploads nothing.
  cat >"$fakebin/xcodebuild" <<EOF
#!/bin/bash
work='$work'
{ printf 'xcodebuild'; printf ' [%s]' "\$@"; printf '\n'; } >>"\$work/calls.log"
case "\${1:-}" in
-version)
  printf 'Xcode 27.2\nBuild version 27B52\n'
  exit 0
  ;;
archive)
  pwd -P >"\$work/archive.cwd"
  /usr/bin/env | /usr/bin/sort >"\$work/archive.env"
  printf '%s\n' "\$@" >"\$work/archive.args"
  if [ -e Config/Local.xcconfig ]; then touch "\$work/archive.saw-local"; fi
  status="\$(cat "\$work/archive-status" 2>/dev/null || echo 0)"
  [ "\$status" = 0 ] || exit "\$status"
  path="" version="" bundle="com.kyukhin.clam" previous=""
  for argument in "\$@"; do
    [ "\$previous" = -archivePath ] && path="\$argument"
    case "\$argument" in
    CURRENT_PROJECT_VERSION=*) version="\${argument#*=}" ;;
    CLAM_BUNDLE_ID=*) bundle="\${argument#*=}" ;;
    esac
    previous="\$argument"
  done
  [ -f "\$work/archive-version" ] && version="\$(cat "\$work/archive-version")"
  mkdir -p "\$path" || exit 70
  plist="\$path/Info.plist"
  plutil -create xml1 "\$plist" &&
    plutil -insert ApplicationProperties -dictionary "\$plist" &&
    plutil -insert ApplicationProperties.CFBundleVersion -string "\$version" "\$plist" &&
    plutil -insert ApplicationProperties.CFBundleIdentifier -string "\$bundle" "\$plist" || exit 70
  exit 0
  ;;
-exportArchive)
  pwd -P >"\$work/export.cwd"
  /usr/bin/env | /usr/bin/sort >"\$work/export.env"
  printf '%s\n' "\$@" >"\$work/export.args"
  previous=""
  for argument in "\$@"; do
    [ "\$previous" = -exportOptionsPlist ] && cp "\$argument" "\$work/export-options.plist"
    previous="\$argument"
  done
  exit "\$(cat "\$work/export-status" 2>/dev/null || echo 0)"
  ;;
esac
exit 64
EOF

  # The fake release guard: prints what the test wrote and exits as it says.
  cat >"$work/fake-tool/clam-checks" <<EOF
#!/bin/bash
echo "clam-checks \$*" >>'$work/calls.log'
[ -f '$work/guard.out' ] && cat '$work/guard.out'
exit "\$(cat '$work/guard-status' 2>/dev/null || echo 0)"
EOF
  chmod +x "$fakebin/swift" "$fakebin/xcodebuild" "$work/fake-tool/clam-checks"
  : >"$work/calls.log"
}

use_fake_guard() {
  printf '%s\n' "$work/fake-tool" >"$work/tool-bin"
}

# Runs the script of the stand-in with a reduced environment: the fakes first on PATH, the home
# and the TMPDIR of the test, and a variable that must not reach the checks or the build.
# The output goes to $work/out and $work/err, the status to $rc.
rc=0
run() {
  (cd "$repo" && /usr/bin/env -i "HOME=$home" "USER=${USER:-$(id -un)}" "TMPDIR=$tmp" \
    "PATH=$fakebin:/usr/bin:/bin:/usr/sbin:/sbin" CLAM_TEST_LEAK=leaked \
    ${extra_env[@]+"${extra_env[@]}"} ./scripts/testflight.sh "$@") >"$work/out" 2>"$work/err"
  rc=$?
}
extra_env=()

plan_id() {
  sed -n 's/^Snapshot id: //p' "$work/out" | head -n 1
}

in_repo_git() {
  (cd "$repo" && GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 git "$@")
}

# --- The checks ---------------------------------------------------------------------------------

current=""
failed_here=0
failed_tests=0
passed_tests=0
skipped_tests=0

begin() {
  current="$1"
  failed_here=0
  extra_env=()
  setup
}

finish() {
  if [ "$failed_here" -eq 0 ]; then
    echo "PASS $current"
    passed_tests=$((passed_tests + 1))
  else
    echo "FAIL $current"
    echo "  --- standard output:"
    sed 's/^/  | /' "$work/out" 2>/dev/null
    echo "  --- standard error:"
    sed 's/^/  | /' "$work/err" 2>/dev/null
    failed_tests=$((failed_tests + 1))
  fi
}

# expect <what is checked> <command...>
expect() {
  local what="$1"
  shift
  if ! "$@"; then
    echo "  FAIL in $current: $what"
    failed_here=1
  fi
}

has_line() { grep -Fxq -- "$2" "$1"; }
has_text() { grep -Fq -- "$2" "$1"; }
lacks_text() { ! grep -Fq -- "$2" "$1"; }
equals() { [ "$1" = "$2" ]; }
exists() { [ -e "$1" ]; }
absent() { [ ! -e "$1" ]; }
tmp_is_empty() { [ -z "$(ls -A "$tmp")" ]; }
no_copy_left() { ! ls -A "$tmp" | grep -q '^clam-clean-copy'; }
no_xcodebuild_but_version() { ! grep '^xcodebuild ' "$work/calls.log" | grep -vqx 'xcodebuild \[-version\]'; }
no_archive_call() { ! grep -q '^xcodebuild \[archive\]' "$work/calls.log"; }
no_export_call() { ! grep -q '^xcodebuild \[-exportArchive\]' "$work/calls.log"; }
check_did_not_run() { [ ! -e "$work/check.env" ]; }
last_line_is() { [ "$(tail -n 1 "$work/out")" = "$1" ]; }
kept_copy() { tail -n 1 "$work/out"; }
no_value_in_output() {
  local value
  for value in "$key_marker" "$team_value" "$profile_value" "$key_id_value" "$issuer_value"; do
    if grep -Fq -- "$value" "$work/out" "$work/err"; then
      return 1
    fi
  done
}
status_is() { [ "$rc" -eq "$1" ]; }
status_is_not_zero() { [ "$rc" -ne 0 ]; }
lacks_text_in_tree() { ! grep -rqF -- "$key_marker" "$1"; }
# The line after a flag in a file of arguments, one per line.
arg_after() { grep -A1 -x -- "$2" "$1" | sed -n 2p; }

# The whole delivery up to the id: the plan, then the run with the id the plan printed.
deliver() {
  run
  local id
  id="$(plan_id)"
  run "$id"
  delivered_id="$id"
}
delivered_id=""

# --- The plan -----------------------------------------------------------------------------------

begin thePlanPrintsTheBranchTheCommitTheFilesTheIdAndTheThreeConditions
printf 'changed\n' >>"$repo/README"
printf 'new\n' >"$repo/new.txt"
rm "$repo/gone.txt"
commit="$(in_repo_git rev-parse HEAD)"
run
expect "exit 0" status_is 0
expect "the branch" has_line "$work/out" "Branch: master"
expect "the commit" has_line "$work/out" "Commit: $commit"
expect "the heading of the files" has_line "$work/out" "Files that differ from the commit:"
expect "a changed file" has_line "$work/out" "   M README"
expect "a deleted file" has_line "$work/out" "   D gone.txt"
expect "a new file" has_line "$work/out" "  ?? new.txt"
expect "the snapshot id" grep -Eq '^Snapshot id: [0-9a-f]{40}$' "$work/out"
expect "the Xcode" has_line "$work/out" "The selected Xcode is 27.x: yes"
expect "the settings" has_line "$work/out" "Config/Local.xcconfig gives the four values: yes"
expect "the key file" has_line "$work/out" "The key file is in place and private: yes"
expect "the last line" last_line_is "Nothing of the app was built or uploaded; only the check tool was built."
expect "no value of the settings and not the key" no_value_in_output
finish

begin thePlanOfACleanTreeSaysNoneAndADetachedHeadSaysSo
in_repo_git checkout -q --detach
run
expect "exit 0" status_is 0
expect "the branch" has_line "$work/out" "Branch: none (HEAD is detached)"
expect "no file differs" has_line "$work/out" "  none"
finish

begin thePlanIdIsTheIdOfTheCleanCopyAndFollowsAChange
run
first="$(plan_id)"
made="$(cd "$repo" && env -i "HOME=$home" "TMPDIR=$work" PATH=/usr/bin:/bin ./scripts/clean-copy.sh)"
expect "the id of clean-copy.sh" equals "$(printf '%s\n' "$made" | sed -n 2p)" "$first"
printf 'x\n' >"$repo/zz-new.txt"
run
second="$(plan_id)"
expect "the plan lists the new file" has_line "$work/out" "  ?? zz-new.txt"
expect "another id after a new file" test "$second" != "$first"
rm "$repo/zz-new.txt"
run
expect "the same id once the file is gone" equals "$(plan_id)" "$first"
finish

begin thePlanBuildsNothingAndLeavesTheTreeTheIndexAndTmpdirAsTheyWere
printf 'changed\n' >>"$repo/README"
printf 'new\n' >"$repo/new.txt"
in_repo_git add README
# A tracked file with a new time and the same content: a `git status` that may write the index
# would write the refreshed stat data back.
touch -t 203001010000 "$repo/Makefile"
before_status="$(in_repo_git --no-optional-locks status --porcelain=v2)"
before_index="$(shasum "$repo/.git/index")"
run
expect "exit 0" status_is 0
expect "git status as before" equals "$(in_repo_git --no-optional-locks status --porcelain=v2)" "$before_status"
expect "the index file as before" equals "$(shasum "$repo/.git/index")" "$before_index"
expect "xcodebuild only asked for its version" no_xcodebuild_but_version
expect "make check did not run" check_did_not_run
expect "nothing left in TMPDIR" tmp_is_empty
expect "no archive in the home" absent "$home/Library"
expect "no DerivedData in the tree" absent "$repo/DerivedData"
expect "only the tool was built" has_text "$work/calls.log" "swift build --package-path Tools/ClamChecks"
finish

begin thePlanSaysWhenAConditionDoesNotHoldAndStillExitsWithZero
rm "$repo/Config/Local.xcconfig"
run
expect "exit 0" status_is 0
expect "the settings do not hold" grep -q '^Config/Local.xcconfig gives the four values: no: ' "$work/out"
expect "the key file does not hold" grep -q '^The key file is in place and private: no: ' "$work/out"
finish

begin thePlanExitsWith2WhenTheGuardCannotTell
use_fake_guard
printf 'Snapshot id: %s\nThe selected Xcode is 27.x: unknown\n' "$(printf '0%.0s' {1..40})" >"$work/guard.out"
echo 2 >"$work/guard-status"
run
expect "exit 2" status_is 2
expect "the lines of the guard are shown" has_line "$work/out" "The selected Xcode is 27.x: unknown"
expect "it says why" has_text "$work/err" "the release guard could not tell every condition (exit 2)"
expect "no line says nothing was built" lacks_text "$work/out" "Nothing of the app was built"
finish

begin thePlanAndTheCopyIgnoreTheGitVariablesOfTheCaller
other="$work/other"
mkdir -p "$other" && (cd "$other" && GIT_CONFIG_GLOBAL=/dev/null git init -q -b master &&
  printf 'other\n' >other.txt)
made="$(cd "$repo" && env -i "HOME=$home" "TMPDIR=$work" PATH=/usr/bin:/bin ./scripts/clean-copy.sh)"
extra_env=("GIT_DIR=$other/.git" "GIT_WORK_TREE=$other" "GIT_INDEX_FILE=$other/.git/index")
run
expect "exit 0" status_is 0
expect "the id is that of the stand-in" equals "$(plan_id)" "$(printf '%s\n' "$made" | sed -n 2p)"
expect "the files are those of the stand-in" lacks_text "$work/out" "other.txt"
finish

begin aSecondArgumentIsRefused
run one two
expect "exit 2" status_is 2
expect "the usage" has_text "$work/err" "usage: scripts/testflight.sh [<snapshot id>]"
expect "nothing ran" absent "$work/check.env"
finish

# --- Step 1: the guard --------------------------------------------------------------------------

begin aWrongIdStopsAtTheGuardBeforeAnythingIsBuilt
run 0000000000000000000000000000000000000000
expect "exit 1" status_is 1
expect "the step is named" has_text "$work/err" "step 1 (the release guard) failed"
expect "the reason of the guard" has_text "$work/err" "release-guard: the confirmed id is not the snapshot id"
expect "the step was announced" has_line "$work/out" "==> Step 1 of 5: the release guard"
expect "step 2 did not start" lacks_text "$work/out" "Step 2 of 5"
expect "make check did not run" check_did_not_run
expect "no archive" no_archive_call
expect "no upload" no_export_call
expect "no copy" tmp_is_empty
finish

begin anEmptyIdIsRefusedByTheGuard
run ""
expect "exit 1" status_is 1
expect "the step is named" has_text "$work/err" "step 1 (the release guard) failed"
expect "make check did not run" check_did_not_run
finish

begin aGuardThatPassesWithOutputStopsTheDelivery
use_fake_guard
echo "something" >"$work/guard.out"
run 0000000000000000000000000000000000000000
expect "exit 1" status_is 1
expect "the step is named" has_text "$work/err" "step 1 (the release guard) failed"
expect "the line of the guard is shown" has_line "$work/err" "something"
expect "make check did not run" check_did_not_run
expect "no copy" tmp_is_empty
finish

begin aGuardThatCannotTellStopsTheDeliveryWithItsStatus
use_fake_guard
echo 2 >"$work/guard-status"
run 0000000000000000000000000000000000000000
expect "exit 2" status_is 2
expect "the step is named" has_text "$work/err" "step 1 (the release guard) failed: the release guard refused the delivery (exit 2)"
expect "make check did not run" check_did_not_run
expect "no copy" tmp_is_empty
finish

begin aToolThatDoesNotBuildStopsTheDelivery
echo 1 >"$work/swift-status"
run 0000000000000000000000000000000000000000
expect "exit 2" status_is 2
expect "the step is named" has_text "$work/err" "step 1 (the release guard) failed: the check tool could not be built"
expect "make check did not run" check_did_not_run
finish

# The guard passes (a fake one), then the script reads the settings itself: a file that changed
# after the guard is judged by the same rule.
settings_case() {
  local name="$1" content="$2" reason="$3"
  begin "$name"
  use_fake_guard
  printf '%s' "$content" >"$repo/Config/Local.xcconfig"
  run 0000000000000000000000000000000000000000
  expect "exit 1" status_is 1
  expect "the step is named" has_text "$work/err" "step 1 (the release guard) failed: Config/Local.xcconfig cannot be read as the release guard reads it"
  expect "the reason: $reason" has_line "$work/err" "Config/Local.xcconfig: testflight.sh: $reason"
  expect "no copy" tmp_is_empty
  expect "make check did not run" check_did_not_run
  expect "no value in the output" no_value_in_output
  finish
}
good_lines="CLAM_TEAM_ID = $team_value
CLAM_RELEASE_PROFILE = $profile_value
CLAM_ASC_KEY_ID = $key_id_value
CLAM_ASC_ISSUER_ID = $issuer_value
"
settings_case theScriptRefusesAKeyThatIsMissing \
  "CLAM_TEAM_ID = $team_value
CLAM_ASC_KEY_ID = $key_id_value
CLAM_ASC_ISSUER_ID = $issuer_value
" "CLAM_RELEASE_PROFILE is missing"
settings_case theScriptRefusesAKeyWrittenTwice \
  "${good_lines}CLAM_TEAM_ID = $team_value
" "CLAM_TEAM_ID is written on 2 lines"
no_value_line="CLAM_TEAM_ID =  $tab "
condition_line="CLAM_TEAM_ID[sdk=iphoneos*] = $team_value"
no_equals_line="CLAM_TEAM_ID $team_value"
parentheses_line='CLAM_RELEASE_PROFILE = $(X)'
braces_line='CLAM_ASC_ISSUER_ID = ${X}'
comment_line="CLAM_ASC_ISSUER_ID = $issuer_value // note"
control_line="CLAM_ASC_KEY_ID = $key_id_value"$'\r'
slash_line="CLAM_ASC_KEY_ID = x/$key_id_value"
reference_reason='refers to another setting with $(...) or ${...}'
settings_case theScriptRefusesAKeyWithoutAValue \
  "${good_lines/CLAM_TEAM_ID = $team_value/$no_value_line}" "CLAM_TEAM_ID has no value"
settings_case theScriptRefusesAKeyWithACondition \
  "${good_lines/CLAM_TEAM_ID = $team_value/$condition_line}" "CLAM_TEAM_ID has a condition in brackets"
settings_case theScriptRefusesAKeyThatIsNoPlainLine \
  "${good_lines/CLAM_TEAM_ID = $team_value/$no_equals_line}" "CLAM_TEAM_ID is not written as KEY = value"
settings_case theScriptRefusesAReferenceWithParentheses \
  "${good_lines/CLAM_RELEASE_PROFILE = $profile_value/$parentheses_line}" \
  "CLAM_RELEASE_PROFILE $reference_reason"
settings_case theScriptRefusesAReferenceWithBraces \
  "${good_lines/CLAM_ASC_ISSUER_ID = $issuer_value/$braces_line}" \
  "CLAM_ASC_ISSUER_ID $reference_reason"
settings_case theScriptRefusesACommentAfterTheValue \
  "${good_lines/CLAM_ASC_ISSUER_ID = $issuer_value/$comment_line}" \
  "CLAM_ASC_ISSUER_ID has a // comment after its value"
settings_case theScriptRefusesAControlCharacter \
  "${good_lines/CLAM_ASC_KEY_ID = $key_id_value/$control_line}" \
  "the line of CLAM_ASC_KEY_ID holds a control character"
settings_case theScriptRefusesAKeyIDWithASlash \
  "${good_lines/CLAM_ASC_KEY_ID = $key_id_value/$slash_line}" \
  "CLAM_ASC_KEY_ID holds a slash, so it names no file in ~/.appstoreconnect/private_keys"
settings_case theScriptRefusesABundleIDWrittenTwice \
  "${good_lines}CLAM_BUNDLE_ID = com.example.one
CLAM_BUNDLE_ID = com.example.two
" "CLAM_BUNDLE_ID is written on 2 lines"
settings_case theScriptRefusesABundleIDWithAReference \
  "${good_lines}CLAM_BUNDLE_ID = com.example.\$(X)
" "CLAM_BUNDLE_ID $reference_reason"

begin theScriptRefusesASettingsFileThatIsASymbolicLink
use_fake_guard
mv "$repo/Config/Local.xcconfig" "$work/settings-elsewhere"
ln -s "$work/settings-elsewhere" "$repo/Config/Local.xcconfig"
run 0000000000000000000000000000000000000000
expect "exit 1" status_is 1
expect "the reason" has_line "$work/err" "Config/Local.xcconfig: testflight.sh: it is a symbolic link; put the file itself there"
expect "make check did not run" check_did_not_run
finish

begin theScriptRefusesASettingsFileWithANulByte
use_fake_guard
printf 'CLAM_TEAM_ID = TEAM\000ID\n' >>"$repo/Config/Local.xcconfig"
run 0000000000000000000000000000000000000000
expect "exit 1" status_is 1
expect "the reason" has_line "$work/err" "Config/Local.xcconfig: testflight.sh: the file holds a NUL byte"
finish

begin theScriptReadsTheLinesTheGuardAccepts
use_fake_guard
cat >"$repo/Config/Local.xcconfig" <<EOF
// A comment: CLAM_TEAM_ID = WRONG
  // CLAM_RELEASE_PROFILE = WRONG
CLAM_TEAM_IDS = WRONG
${tab}CLAM_TEAM_ID${tab}=${tab} $team_value ${tab}
CLAM_RELEASE_PROFILE=$profile_value
CLAM_ASC_KEY_ID = $key_id_value
CLAM_ASC_ISSUER_ID = $issuer_value
OTHER = x
EOF
printf 'CLAM_BUNDLE_ID = com.example.Clam' >>"$repo/Config/Local.xcconfig"
# The fake guard prints no id, so the id comes from clean-copy.sh.
made="$(cd "$repo" && env -i "HOME=$home" "TMPDIR=$work" PATH=/usr/bin:/bin ./scripts/clean-copy.sh)"
run "$(printf '%s\n' "$made" | sed -n 2p)"
expect "exit 0" status_is 0
expect "the team, cut of its blanks" has_line "$work/archive.args" "CLAM_TEAM_ID=$team_value"
expect "the profile of a line without blanks around =" has_line "$work/archive.args" "CLAM_RELEASE_PROFILE=$profile_value"
expect "the key id" has_line "$work/archive.args" "CLAM_ASC_KEY_ID=$key_id_value"
expect "the issuer id" has_line "$work/archive.args" "CLAM_ASC_ISSUER_ID=$issuer_value"
expect "the bundle id of a last line without a line feed" has_line "$work/archive.args" "CLAM_BUNDLE_ID=com.example.Clam"
expect "no other key" lacks_text "$work/archive.args" "OTHER"
expect "no commented value" lacks_text "$work/archive.args" "WRONG"
finish

begin theKeyFileMustStillBeAFileOfItsOwn
use_fake_guard
key_reason="the key file ~/.appstoreconnect/private_keys/AuthKey_<CLAM_ASC_KEY_ID>.p8 is not a regular file"
rm "$key_file"
run $zeros
expect "no key file: exit 1" status_is 1
expect "no key file: the reason names no key id" has_text "$work/err" "$key_reason"
printf '%s\n' "$key_marker" >"$work/key-elsewhere"
ln -s "$work/key-elsewhere" "$key_file"
run $zeros
expect "a link: exit 1" status_is 1
expect "a link: the reason" has_text "$work/err" "$key_reason"
expect "make check did not run" check_did_not_run
expect "no value in the output" no_value_in_output
finish

# --- Step 2: the copy and the checks ------------------------------------------------------------

begin aCopyWhoseIdIsNotTheConfirmedIdStopsAndIsKept
use_fake_guard
run 0000000000000000000000000000000000000000
copy="$(kept_copy)"
expect "exit 1" status_is 1
expect "the step is named" has_text "$work/err" "step 2 (the clean copy and make check in it) failed: the snapshot id of the copy is not the confirmed id"
expect "make check did not run" check_did_not_run
expect "no archive" no_archive_call
expect "the copy is kept and its path is the last line" exists "$copy/README"
expect "the copy is under TMPDIR" equals "${copy%/*}" "$tmp"
finish

begin aSettingsFileThatGitDoesNotIgnoreStopsTheDeliveryBeforeTheChecks
printf 'DerivedData/\n.build/\n' >"$repo/.gitignore"
deliver
copy="$(kept_copy)"
expect "exit 1" status_is 1
expect "the step is named" has_text "$work/err" "step 2 (the clean copy and make check in it) failed: Config/Local.xcconfig is in the copy; it must stay out of it"
expect "make check did not run" check_did_not_run
expect "no archive" no_archive_call
expect "the copy is kept" exists "$copy/Makefile"
finish

begin aFailedCheckInTheCopyStopsBeforeTheArchiveAndKeepsTheCopy
touch "$work/fail-check"
deliver
copy="$(kept_copy)"
expect "an error exit" status_is_not_zero
expect "the step is named" has_text "$work/err" "step 2 (the clean copy and make check in it) failed: make check failed in the copy"
expect "make check ran" exists "$work/check.env"
expect "no archive" no_archive_call
expect "no upload" no_export_call
expect "the copy is kept and its path is the last line" exists "$copy/Makefile"
finish

begin makeCheckRunsInTheCopyWithTheReducedEnvironment
extra_env=("CONFIRM=leaked")
deliver
expect "exit 0" status_is 0
expect "make check ran in the copy" grep -q "^$tmp/clam-clean-copy\." "$work/check.cwd"
expect "not in the stand-in" lacks_text "$work/check.cwd" "$repo"
expect "PATH is reduced" has_line "$work/check.env" "PATH=/usr/bin:/bin:/usr/sbin:/sbin"
expect "HOME" has_line "$work/check.env" "HOME=$home"
expect "TMPDIR" has_line "$work/check.env" "TMPDIR=$tmp"
expect "no variable of the caller" lacks_text "$work/check.env" "CLAM_TEST_LEAK"
expect "no CONFIRM" lacks_text "$work/check.env" "CONFIRM"
expect "no settings file in the copy" absent "$work/check.saw-local"
finish

# --- Step 3: the archive ------------------------------------------------------------------------

begin theArchiveIsReleaseForADeviceFromTheCopyWithTheUTCTimeAndTheValues
earliest="$(date -u +%Y%m%d%H%M)"
deliver
latest="$(date -u +%Y%m%d%H%M)"
build="$(sed -n 's/^CURRENT_PROJECT_VERSION=//p' "$work/archive.args")"
day="${build:0:4}-${build:4:2}-${build:6:2}"
expect "exit 0" status_is 0
expect "the build number is the UTC time" test "$build" -ge "$earliest" -a "$build" -le "$latest"
expect "the build number has twelve digits" grep -Eqx 'CURRENT_PROJECT_VERSION=[0-9]{12}' "$work/archive.args"
expect "the first argument" equals "$(head -n 1 "$work/archive.args")" "archive"
expect "the project" equals "$(arg_after "$work/archive.args" -project)" "Clam.xcodeproj"
expect "the scheme" equals "$(arg_after "$work/archive.args" -scheme)" "Clam"
expect "Release" equals "$(arg_after "$work/archive.args" -configuration)" "Release"
expect "for any iOS device" equals "$(arg_after "$work/archive.args" -destination)" "generic/platform=iOS"
expect "into the archives of Xcode" equals "$(arg_after "$work/archive.args" -archivePath)" \
  "$home/Library/Developer/Xcode/Archives/$day/Clam $build.xcarchive"
expect "the derived data in the copy" grep -q "^$tmp/clam-clean-copy\..*/DerivedData/" \
  <(arg_after "$work/archive.args" -derivedDataPath)
expect "no signing setting overridden" test -z "$(grep -E '^(CODE_SIGN|PROVISIONING|DEVELOPMENT_TEAM)' "$work/archive.args")"
expect "the archive exists" exists "$home/Library/Developer/Xcode/Archives/$day/Clam $build.xcarchive/Info.plist"
expect "the team" has_line "$work/archive.args" "CLAM_TEAM_ID=$team_value"
expect "the profile" has_line "$work/archive.args" "CLAM_RELEASE_PROFILE=$profile_value"
expect "the key id" has_line "$work/archive.args" "CLAM_ASC_KEY_ID=$key_id_value"
expect "the issuer id" has_line "$work/archive.args" "CLAM_ASC_ISSUER_ID=$issuer_value"
expect "no bundle id when the file sets none" lacks_text "$work/archive.args" "CLAM_BUNDLE_ID"
expect "no xcconfig file is handed in" lacks_text "$work/archive.args" "xcconfig"
expect "built in the copy" grep -q "^$tmp/clam-clean-copy\." "$work/archive.cwd"
expect "no settings file in the copy" absent "$work/archive.saw-local"
expect "with the reduced environment" has_line "$work/archive.env" "PATH=/usr/bin:/bin:/usr/sbin:/sbin"
expect "no variable of the caller" lacks_text "$work/archive.env" "CLAM_TEST_LEAK"
expect "the archive came after make check" exists "$work/check.env"
finish

begin aValueWithADollarReachesTheBuildAsItIsWritten
sed -i '' "s/^CLAM_RELEASE_PROFILE = .*/CLAM_RELEASE_PROFILE = Example \$HOME \$\$ Profile/" "$repo/Config/Local.xcconfig"
printf 'CLAM_BUNDLE_ID = com.example.Clam\n' >>"$repo/Config/Local.xcconfig"
deliver
expect "exit 0" status_is 0
expect "every dollar is doubled for xcodebuild" has_line "$work/archive.args" "CLAM_RELEASE_PROFILE=Example \$\$HOME \$\$\$\$ Profile"
expect "the bundle id of the file" has_line "$work/archive.args" "CLAM_BUNDLE_ID=com.example.Clam"
expect "the export options hold the profile as written" equals \
  "$(/usr/libexec/PlistBuddy -c 'Print :provisioningProfiles:com.example.Clam' "$work/export-options.plist")" \
  "Example \$HOME \$\$ Profile"
finish

begin aFailedArchiveStopsBeforeTheUploadAndKeepsTheCopy
echo 65 >"$work/archive-status"
deliver
copy="$(kept_copy)"
expect "the status of xcodebuild" status_is 65
expect "the step is named" has_text "$work/err" "step 3 (the Release archive) failed: xcodebuild archive failed (exit 65)"
expect "no upload" no_export_call
expect "the copy is kept" exists "$copy/Makefile"
finish

begin anArchiveWithAnotherBuildNumberIsNotUploaded
echo 1 >"$work/archive-version"
deliver
expect "exit 1" status_is 1
expect "the step is named" has_text "$work/err" "step 3 (the Release archive) failed: the archive has the build number 1"
expect "no upload" no_export_call
finish

# --- Step 4: the upload -------------------------------------------------------------------------

begin theUploadGetsTheKeyByItsPathAndTheOptionsOfTheSpec
deliver
options="$work/export-options.plist"
read_option() { /usr/libexec/PlistBuddy -c "Print :$1" "$options"; }
expect "exit 0" status_is 0
expect "the first argument" equals "$(head -n 1 "$work/export.args")" "-exportArchive"
expect "the path of the key" equals "$(arg_after "$work/export.args" -authenticationKeyPath)" "$key_file"
expect "the key id" equals "$(arg_after "$work/export.args" -authenticationKeyID)" "$key_id_value"
expect "the issuer id" equals "$(arg_after "$work/export.args" -authenticationKeyIssuerID)" "$issuer_value"
expect "the archive of step 3" equals "$(arg_after "$work/export.args" -archivePath)" \
  "$(arg_after "$work/archive.args" -archivePath)"
expect "the options are in the copy" grep -q "^$tmp/clam-clean-copy\..*/DerivedData/ExportOptions.plist$" \
  <(arg_after "$work/export.args" -exportOptionsPlist)
expect "the key path is the only argument that names the key folder" equals \
  "$(grep -c 'appstoreconnect' "$work/export.args")" "1"
expect "method" equals "$(read_option method)" "app-store-connect"
expect "destination" equals "$(read_option destination)" "upload"
expect "signing style" equals "$(read_option signingStyle)" "manual"
expect "team" equals "$(read_option teamID)" "$team_value"
expect "the profile for the bundle id" equals "$(read_option provisioningProfiles:com.kyukhin.clam)" "$profile_value"
expect "the build number stays" equals "$(read_option manageAppVersionAndBuildNumber)" "false"
expect "internal testing only" equals "$(read_option testFlightInternalTestingOnly)" "true"
expect "no other option" equals "$(plutil -convert json -o - "$options" | grep -o '"[A-Za-z.]*":' | sort | tr '\n' ' ')" \
  '"com.kyukhin.clam": "destination": "manageAppVersionAndBuildNumber": "method": "provisioningProfiles": "signingStyle": "teamID": "testFlightInternalTestingOnly": '
expect "the upload is the last call" equals "$(grep '^xcodebuild ' "$work/calls.log" | tail -n 1 | cut -d' ' -f2)" "[-exportArchive]"
expect "with the reduced environment" has_line "$work/export.env" "PATH=/usr/bin:/bin:/usr/sbin:/sbin"
expect "no variable of the caller" lacks_text "$work/export.env" "CLAM_TEST_LEAK"
finish

begin aFailedUploadKeepsTheCopyAndPrintsItsPath
echo 70 >"$work/export-status"
deliver
copy="$(kept_copy)"
expect "the status of xcodebuild" status_is 70
expect "the step is named" has_text "$work/err" "step 4 (the upload to TestFlight) failed: xcodebuild -exportArchive failed (exit 70)"
expect "the copy is kept and its path is the last line" exists "$copy/Makefile"
expect "the kept copy holds no key" lacks_text_in_tree "$copy"
finish

# --- Step 5 and the whole run -------------------------------------------------------------------

begin aSuccessPrintsTheBuildNumberTheCommitAndTheIdAndRemovesTheCopy
commit="$(in_repo_git rev-parse HEAD)"
deliver
build="$(sed -n 's/^CURRENT_PROJECT_VERSION=//p' "$work/archive.args")"
expect "exit 0" status_is 0
expect "the build number" has_line "$work/out" "Build number: $build"
expect "the commit" has_line "$work/out" "Commit: $commit"
expect "the snapshot id" has_line "$work/out" "Snapshot id: $delivered_id"
expect "the copy is removed" no_copy_left
expect "nothing left in TMPDIR" tmp_is_empty
expect "the steps in their order" equals "$(grep '^==> Step' "$work/out" | cut -d' ' -f3)" "$(printf '1\n2\n3\n4\n5')"
expect "no value of the settings and not the key" no_value_in_output
finish

# The plan and the whole delivery run under a sandbox that kills any process that reads the data
# of the stand-in key file. A killed reader can go unseen in the output: inside `$(...)`, or
# behind a redirection of standard error, bash prints no notice, and a script may ignore the
# status. So the test also reads the denials that the kernel writes to the unified log: none
# may name the key file. A control file, denied by the same profile and read after the delivery,
# proves that the log shows a denial of this run.
sandboxed() {
  (cd "$repo" && sandbox-exec -p "$profile" /usr/bin/env -i "HOME=$home" \
    "USER=${USER:-$(id -un)}" "TMPDIR=$tmp" "PATH=$fakebin:/usr/bin:/bin:/usr/sbin:/sbin" \
    ./scripts/testflight.sh "$@") >"$work/out" 2>"$work/err"
  rc=$?
}
# The notice bash prints for a child killed by SIGKILL (`line 12:  4398 Killed: 9  wc -c …`),
# and a status 137 as the script prints a failed step (`… failed (exit 137)`). Both forms are
# matched whole, so that a commit, a snapshot id, a path or a build number that holds the digits
# 137 does not match.
no_killed_line() { ! grep -qE '[0-9]+ Killed: 9( |$)|\(exit 137\)' "$work/out" "$work/err"; }

begin noProcessOfTheDeliveryReadsTheKeyFile
if sandbox-exec -p '(version 1)(allow default)' /usr/bin/true 2>/dev/null; then
  control="$work/control-$number-$$.txt"
  printf 'control\n' >"$control"
  profile="(version 1)(allow default)(deny file-read-data (literal \"$key_file\") \
(literal \"$control\") (with send-signal SIGKILL))"
  since="$(date '+%Y-%m-%d %H:%M:%S')"
  sandboxed
  id="$(plan_id)"
  expect "the plan passes" status_is 0
  expect "the plan has no Killed line" no_killed_line
  sandboxed "$id"
  expect "the whole delivery passes" status_is 0
  expect "the upload ran" exists "$work/export.args"
  expect "the delivery has no Killed line and no status 137" no_killed_line
  # The control, last. Two commands, so that the subshell waits for the killed one and its
  # notice goes to /dev/null.
  (
    sandbox-exec -p "$profile" /bin/cat "$control"
    exit $?
  ) >/dev/null 2>&1
  expect "the control: a read of the control file is killed" test "$?" -eq 137
  log show --start "$since" --style compact --predicate 'sender == "Sandbox"' \
    >"$work/sandbox.log" 2>&1
  log_status=$?
  expect "log show can be run here (exit $log_status: $(head -n 1 "$work/sandbox.log"))" \
    test "$log_status" -eq 0
  expect "the log shows the denial of the control, so it can show one of the key file (the \
log holds $(grep -c . "$work/sandbox.log") lines; is reading the log allowed here?)" \
    has_text "$work/sandbox.log" "deny(1) file-read-data $control"
  expect "the log shows no denial of the key file" lacks_text "$work/sandbox.log" "$key_file"
  finish
else
  echo "SKIP $current: sandbox-exec cannot run here, so this test proves nothing on this machine"
  skipped_tests=$((skipped_tests + 1))
fi

begin theMakefilePassesConfirmAsItsOneArgumentAndNothingElse
mkdir -p "$work/mk/scripts"
cp "$real/Makefile" "$work/mk/Makefile"
cat >"$work/mk/scripts/testflight.sh" <<EOF
#!/bin/bash
{ echo "\$#"; for argument in "\$@"; do printf '[%s]\n' "\$argument"; done; } >'$work/mk.args'
EOF
chmod +x "$work/mk/scripts/testflight.sh"
make_args() {
  env -i "PATH=/usr/bin:/bin" "HOME=$home" /usr/bin/make -s -C "$work/mk" testflight "$@" &&
    cat "$work/mk.args"
}
expect "without CONFIRM no argument" equals "$(make_args)" "0"
expect "the id as the one argument" equals "$(make_args CONFIRM=0123abc)" "$(printf '1\n[0123abc]')"
expect "an empty CONFIRM is one empty argument" equals "$(make_args CONFIRM=)" "$(printf '1\n[]')"
# No shell reads the value: blanks, quotes, backticks and a semicolon arrive as they were typed.
# A `$` is read by make itself, as in any variable of its command line; an id has none.
expect "a value with blanks and shell signs arrives unchanged" equals \
  "$(make_args 'CONFIRM=a b; echo `y` "z" '\''w'\'' \ x')" \
  "$(printf '1\n[%s]' 'a b; echo `y` "z" '\''w'\'' \ x')"
expect "one recipe calls the script" equals "$(grep -c 'scripts/testflight.sh' "$real/Makefile")" "1"
finish

begin nothingElseCallsTheDeliveryAndTheScriptDoesNotTrace
callers="$(cd "$real" && git grep -l --untracked -e 'testflight\.sh' -- .github scripts Makefile 2>/dev/null | sort)"
expect "only the Makefile and the tests name the script" equals "$callers" \
  "$(printf 'Makefile\nscripts/testflight-tests.sh\nscripts/testflight.sh')"
expect "no trace" lacks_text "$real/scripts/testflight.sh" "set -x"
expect "no xtrace" lacks_text "$real/scripts/testflight.sh" "xtrace"
expect "no source of a file" test -z "$(grep -nE '^[[:space:]]*(source|\.)[[:space:]]' "$real/scripts/testflight.sh")"
expect "no eval" test -z "$(grep -nw 'eval' "$real/scripts/testflight.sh")"
expect "no cat, cp or openssl" test -z "$(grep -nwE 'cat|cp|openssl' "$real/scripts/testflight.sh" | grep -v '^[0-9]*: *#')"
# The path of the key file is made once, looked at with `test`, and given to -authenticationKeyPath.
expect "the path of the key goes into a look and -authenticationKeyPath only" equals \
  "$(grep -F 'key_path' "$real/scripts/testflight.sh" | sed 's/^ *//')" \
  "$(printf '%s\n' \
    'local team profile key_id issuer bundle key_path options shown_version shown_bundle i' \
    'key_path="$HOME/.appstoreconnect/private_keys/AuthKey_$key_id.p8"' \
    'if [ -L "$key_path" ] || [ ! -f "$key_path" ]; then' \
    '-authenticationKeyPath "$key_path" \')"
finish

echo
echo "$passed_tests passed, $failed_tests failed, $skipped_tests skipped"
[ "$failed_tests" -eq 0 ]
