# The commands that decide whether a change is clean. They need macOS, git and the Swift of
# the selected Xcode, and make no network request.
# Spec: docs/specs/E-03-automated-code-review.md, "Commands";
# docs/specs/E-01-project-skeleton.md, "Commands".

TOOL_PACKAGE := Tools/ClamChecks
# The `swift format` step: the Swift files of the checked set, as git lists them.
FORMAT_SCRIPT := scripts/swift-format.sh
# A compiler warning in the tool fails the build, so it fails lint, test-tools and check.
SWIFT_FLAGS := -Xswiftc -warnings-as-errors
# The commands of the check tool that `make lint` runs after the formatter, one after the other.
CHECKS := language whitespace tracked-files secrets dependencies boundaries

.PHONY: lint format test-tools build test ui-test archive check clean-check testflight

# Runs the formatting check first, then every command of the check tool. Every step runs even
# when another fails, every violation is printed, and the exit is an error if any step failed.
lint:
	@status=0; \
	$(FORMAT_SCRIPT) lint || status=1; \
	swift build --package-path $(TOOL_PACKAGE) $(SWIFT_FLAGS) --product clam-checks || exit 1; \
	bin="$$(swift build --package-path $(TOOL_PACKAGE) $(SWIFT_FLAGS) --show-bin-path)" || exit 1; \
	for check in $(CHECKS); do \
		"$$bin/clam-checks" "$$check" || status=1; \
	done; \
	exit $$status

# Rewrites the Swift files of the checked set in place with the rules of `.swift-format`.
format:
	@$(FORMAT_SCRIPT) format

test-tools:
	@swift test --package-path $(TOOL_PACKAGE) $(SWIFT_FLAGS)

# The next four commands print the version of Xcode first and write their output under
# DerivedData/ in the root of the tree. `build`, `test` and `ui-test` run on the simulator that
# scripts/pick-simulator.sh picks from the installed ones; `archive` builds for a device
# (generic/platform=iOS) and picks none.

# The app, Debug, for the iOS Simulator. A compiler warning fails the build.
build:
	@scripts/build.sh

# The unit tests of every module of Packages/ClamKit, on a simulator.
test:
	@scripts/test.sh

# The UI tests of the app, on a simulator.
ui-test:
	@scripts/ui-test.sh

# A Release archive of the app for a device, without signing. `make testflight` with CONFIRM
# makes the signed one.
archive:
	@scripts/archive.sh

# Every check, in the tree it is run in. `make lint` reports every violation of its own steps;
# the steps after it stop at the first one that fails.
check:
	@swift --version
	@$(MAKE) --no-print-directory lint
	@$(MAKE) --no-print-directory test-tools
	@$(MAKE) --no-print-directory build
	@$(MAKE) --no-print-directory test
	@$(MAKE) --no-print-directory ui-test
	@$(MAKE) --no-print-directory archive

# `make check` on a clean copy of the tree: a new git repository under $TMPDIR with one commit
# that holds what git would commit from the working tree now, run with a reduced environment. It
# prints the path of the copy and the snapshot id first. After a success the copy is removed;
# after a failure it stays and the script prints its path last. The command of QA
# and of the committer's final check (spec E-01, "The clean copy").
clean-check:
	@scripts/clean-check.sh

# The plan of a delivery to TestFlight: the branch, the commit, the files that differ from it,
# the snapshot id and whether the Mac is ready. It builds nothing but the check tool and uploads
# nothing. `make testflight CONFIRM=<the snapshot id>` is the delivery: the release guard, a
# clean copy, every check in it, the signed Release archive and the upload (spec E-01,
# "TestFlight delivery"). Only the dispatcher runs it, on kyukhin's word for that one build.
# make puts a variable of its command line into the environment of the recipe, and the shell
# hands it to the script as its one argument, unread; without CONFIRM the script gets none.
testflight:
	@scripts/testflight.sh $${CONFIRM+"$$CONFIRM"}
