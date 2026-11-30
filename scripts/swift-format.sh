#!/bin/bash
# Runs `swift format` over the Swift files of the checked set: every tracked file and every
# untracked file that git does not ignore (spec E-03, "The check tool"). git decides the set, so
# build output (`.build/`, `DerivedData/`) is never read. The rules are in `.swift-format`.
#
#   scripts/swift-format.sh lint     reports every formatting violation; exits with an error if
#                                    there is one (`swift format lint --strict`)
#   scripts/swift-format.sh format   rewrites the files in place
#
# Spec: docs/specs/E-01-project-skeleton.md, "Commands".
set -u

mode="${1:-}"
case "$mode" in
lint) command=(lint --strict) ;;
format) command=(format --in-place) ;;
*)
  echo "usage: scripts/swift-format.sh lint|format" >&2
  exit 2
  ;;
esac

root="$(git rev-parse --show-toplevel)" || {
  echo "swift-format.sh: not inside a git working tree" >&2
  exit 2
}
cd "$root" || exit 2

# A file of the set is a regular file below no symbolic link. A tracked file that is deleted in
# the working tree is still in git's list and is skipped, as the check tool skips it. A link is
# skipped so that `format` never rewrites a file outside the repository.
is_plain_file() {
  local rest="$1"
  [ -f "$rest" ] || return 1
  while :; do
    [ -L "$rest" ] && return 1
    case "$rest" in
    */*) rest="${rest%/*}" ;;
    *) return 0 ;;
    esac
  done
}

list="$(mktemp "${TMPDIR:-/tmp}/swift-format.XXXXXX")" || exit 2
trap 'rm -f "$list"' EXIT
git ls-files -z --cached --others --exclude-standard --deduplicate -- '*.swift' >"$list" || {
  echo "swift-format.sh: git ls-files failed" >&2
  exit 2
}

files=()
# The names are NUL separated: a name can hold a space or a newline.
while IFS= read -r -d '' path; do
  if is_plain_file "$path"; then
    # A name that starts with `-` must not read as an option.
    case "$path" in
    -*) path="./$path" ;;
    esac
    files+=("$path")
  fi
done <"$list"

# A tree without a Swift file passes.
if [ "${#files[@]}" -eq 0 ]; then
  exit 0
fi

# xargs splits a long list into several runs and exits with an error if any run failed.
printf '%s\0' "${files[@]}" | xargs -0 swift format "${command[@]}"
