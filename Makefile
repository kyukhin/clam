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
CHECKS := language whitespace tracked-files secrets

.PHONY: lint format test-tools test check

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

# The unit tests of every module of Packages/ClamKit, on a simulator that the script picks. The
# script prints the version of Xcode first and writes its output under DerivedData/.
test:
	@scripts/test.sh

check:
	@swift --version
	@$(MAKE) --no-print-directory lint
	@$(MAKE) --no-print-directory test-tools
	@$(MAKE) --no-print-directory test
