#!/bin/bash
# Makes a clean copy of the working tree and prints where it is. Nothing else: it runs no check
# and removes nothing that it did not make (`scripts/clean-check.sh` runs the checks and removes
# the folder; the delivery of E-01 makes its copy with this script too).
#
# The copy is a new git repository in a new folder under $TMPDIR, with one commit that holds
# exactly what git would commit from the working tree now: every tracked file with the content it
# has on disk, and every untracked file that git does not ignore. No ignored file is in it, and
# neither is a tracked file that is deleted in the working tree. A tracked file that .gitignore
# also matches is in it. A symbolic link stays a link, and the executable bit stays.
#
# The working tree and its index are not touched: git adds the tree into a copy of the index
# (GIT_INDEX_FILE) and writes the new objects into a temporary object folder, so that no
# `git add`, `git stash` or checkout runs against the real ones. The files of that tree are then
# written into the new folder and committed there, with a fixed identity and none of the user's
# git configuration. The tree of that commit is the snapshot id: the script stops if it is not
# the tree that the working tree gave.
#
# Output, on standard output and nothing else: two lines, the path of the copy and the snapshot
# id (the id of the git tree of the copy's one commit, `git rev-parse 'HEAD^{tree}'`). On any
# failure the script says why on standard error, removes the folder it made and exits with an
# error.
#
# Spec: docs/specs/E-01-project-skeleton.md, "The clean copy".
set -u

# The environment of a hook or of another git command must not steer the git commands below.
unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_OBJECT_DIRECTORY GIT_ALTERNATE_OBJECT_DIRECTORIES

root="$(cd "$(dirname "$0")/.." && pwd -P)" || exit 2
cd "$root" || exit 2

# Only what this script makes is ever removed: both paths come from `mktemp -d` and are empty
# until it succeeds.
scratch=""
copy=""
keep_copy=no
cleanup() {
  if [ -n "$scratch" ]; then
    rm -rf "$scratch"
  fi
  if [ "$keep_copy" = no ] && [ -n "$copy" ]; then
    rm -rf "$copy"
  fi
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

fail() {
  echo "clean-copy.sh: $*" >&2
  exit 2
}

top="$(git rev-parse --show-toplevel)" || fail "not inside a git working tree"
[ "$(cd "$top" && pwd -P)" = "$root" ] || fail "scripts/ is not in the root of a git working tree"

real_index="$(git rev-parse --path-format=absolute --git-path index)" ||
  fail "git rev-parse --git-path index failed"
real_objects="$(git rev-parse --path-format=absolute --git-path objects)" ||
  fail "git rev-parse --git-path objects failed"

base="${TMPDIR:-/tmp}"
base="${base%/}"
scratch="$(mktemp -d "$base/clam-clean-copy-scratch.XXXXXX")" || fail "cannot make a folder under $base"
copy="$(mktemp -d "$base/clam-clean-copy.XXXXXX")" || fail "cannot make a folder under $base"

# The git commands that read the working tree: a copy of the real index, and new objects into a
# temporary folder that sees the real ones. The user's git configuration applies here, because
# "what git would commit" is decided by it (a global excludes file, for one).
tmp_index="$scratch/index"
tmp_objects="$scratch/objects"
mkdir "$tmp_objects" || fail "cannot make a folder under $scratch"
if [ -e "$real_index" ]; then
  # -p keeps the modification times, so that git sees the stat data of the entries as the real
  # index does.
  cp -p "$real_index" "$tmp_index" || fail "cannot copy the index"
fi
from_working_tree() {
  GIT_INDEX_FILE="$tmp_index" \
    GIT_OBJECT_DIRECTORY="$tmp_objects" \
    GIT_ALTERNATE_OBJECT_DIRECTORIES="$real_objects" \
    git "$@"
}

# The git commands that run in the copy: no configuration of the user or of the system, so that
# the copy depends on nothing of this Mac.
in_copy() {
  (cd "$copy" && GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 git "$@")
}

from_working_tree add -A || fail "git add -A into the temporary index failed"

# A nested repository or a submodule cannot be written as a folder of files.
if from_working_tree ls-files --stage | grep -q '^160000 '; then
  fail "the tree holds a submodule or a nested git repository; a clean copy cannot"
fi

tree="$(from_working_tree write-tree)" || fail "git write-tree failed"
[ -n "$tree" ] || fail "git write-tree printed nothing"

# The names are NUL separated: a name can hold a space or a letter that is not ASCII.
list="$scratch/files"
from_working_tree ls-files -z >"$list" || fail "git ls-files failed"

# The files are written from the objects that `git add` made, with the links and the executable
# bits of the index, into the empty folder of the copy.
from_working_tree checkout-index -a -q --ignore-skip-worktree-bits --prefix="$copy/" ||
  fail "git checkout-index into the copy failed"

in_copy init -q -b master || fail "git init in the copy failed"
# `update-index --add` takes the paths as they are: no ignore rule drops a file that is in the
# list, as `git add -A` in the copy would drop a tracked file that .gitignore matches.
in_copy update-index --add -z --stdin <"$list" || fail "git update-index in the copy failed"

copy_tree="$(in_copy write-tree)" || fail "git write-tree in the copy failed"
[ "$copy_tree" = "$tree" ] ||
  fail "the files of the copy make the tree $copy_tree, not $tree of the working tree"

in_copy \
  -c user.name="Clam clean copy" \
  -c user.email="clean-copy@invalid" \
  -c commit.gpgsign=false \
  commit -q --no-verify --no-gpg-sign -m "Clean copy of the working tree" ||
  fail "git commit in the copy failed"

snapshot="$(in_copy rev-parse 'HEAD^{tree}')" || fail "git rev-parse in the copy failed"
[ "$snapshot" = "$tree" ] || fail "the commit in the copy holds the tree $snapshot, not $tree"

status="$(in_copy status --porcelain)" || fail "git status in the copy failed"
[ -z "$status" ] || fail "the copy is not clean after its commit"

keep_copy=yes
echo "$copy"
echo "$snapshot"
