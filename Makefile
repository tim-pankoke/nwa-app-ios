# Targets are documented in CLAUDE.md (Commands).

PROJECT := App/NWA.xcodeproj
SCHEME := NWA
# The one simulator the UI tests and make run run on, at the newest iOS it is
# installed with. It exists on this machine and on CI's runner image.
DEVICE ?= iPhone 17
# xcodebuild's builds and result bundles. Two runs must not share them: one in
# another worktree has its own, and a second run at the same time in the same
# worktree sets its own.
BUILD_DIR ?= .build
DERIVED_DATA := $(BUILD_DIR)/DerivedData
RESULT := $(BUILD_DIR)/e2e.xcresult
# Where make e2e puts the screenshots the UI tests take.
SCREENSHOTS ?= artifacts/e2e
# ONLY=<target>/<class>[/<method>] runs only those UI tests; several are
# separated by spaces.
ONLY ?=
# PAGES='<page> ...' renews the fingerprints of only those pages of the club,
# such as still/505 or normen (club-pages.sh).
PAGES ?=
# The Rule book's document, which sheet-for-check reads and enter-check changes.
DOCUMENT ?= Core/Sources/NWACore/Resources/rule-book.v1.json
# WATERS='<number> ...' names the Waters of the club for these two, such as
# WATERS='505 720'. sheet-for-check also takes WATERS=unchecked, and without it
# takes them all.
WATERS ?=
# Where sheet-for-check writes the sheet.
SHEET ?= artifacts/sheet-for-check.md
CHECK_TOOL := swift run --package-path Core CheckTool

# How many simulators make e2e runs the UI tests on at once: xcodebuild clones
# $(DEVICE) that many times and gives each clone a share of the test classes.
# WORKERS=1, and every run with ONLY, tests on $(DEVICE) itself.
WORKERS ?= 4
# REUSE=1 hands over the screenshots of the last full run in $(BUILD_DIR) that
# passed, in place of running the UI tests, where it tested HEAD and the
# worktree has no change since (last-full-run.sh). It never applies with ONLY.
REUSE ?=
LAST_RUN := $(BUILD_DIR)/last-full-run

# How many clones of $(DEVICE) make e2e tests on: none with ONLY or WORKERS=1.
CLONES := $(if $(or $(ONLY),$(filter 1,$(WORKERS))),,$(WORKERS))
PARALLEL := $(if $(CLONES),-parallel-testing-enabled YES -parallel-testing-worker-count $(CLONES),-parallel-testing-enabled NO)

XCODEBUILD := xcodebuild -quiet -project $(PROJECT) -scheme $(SCHEME) -derivedDataPath $(DERIVED_DATA)

.PHONY: build check check-app check-core check-format check-scripts check-xcode deps e2e enter-check fingerprints fmt run sheet-for-check

## check: the format lint, the package's unit tests, the app's build with warnings as errors, and the *_test.sh in .github/scripts/
check: check-format check-core check-app check-scripts

# deps switches on the git hooks in .githooks/. Every target that an agent
# runs before it commits depends on it.
deps:
	bash .github/scripts/install-hooks.sh

# The Xcode that builds is the one .xcode-version pins, here and in CI.
check-xcode:
	@bash .github/scripts/check-xcode.sh

check-format: deps
	swift format lint --strict --recursive --parallel App Core

check-core: deps check-xcode
	swift test --package-path Core

# Builds the app and its UI tests for the simulator, without running them, so
# it needs no simulator device.
check-app: deps check-xcode
	$(XCODEBUILD) -destination 'generic/platform=iOS Simulator' build-for-testing

check-scripts: deps
	@for test in .github/scripts/*_test.sh; do echo "bash $$test"; bash "$$test" || exit 1; done

## build: build the app for the simulator
build: deps check-xcode
	$(XCODEBUILD) -destination 'generic/platform=iOS Simulator' build

## run: build the app, and install and launch it on the simulator $(DEVICE)
# It runs the app on the device make e2e tests on (boot-simulator.sh).
run: build
	device=$$(bash .github/scripts/boot-simulator.sh '$(DEVICE)') && \
	xcrun simctl install "$$device" $(DERIVED_DATA)/Build/Products/Debug-iphonesimulator/NWA.app && \
	xcrun simctl launch "$$device" de.tim-pankoke.NWA

## e2e: the UI tests on clones of the simulator $(DEVICE); their screenshots in artifacts/e2e/
# It builds the app and its UI tests for the device first, then runs the tests
# on that build. A full run tests on $(WORKERS) clones of the device at once,
# which xcodebuild makes, boots, waits for and removes. A run on the device
# itself, with ONLY or WORKERS=1, boots it after the build and waits until the boot has finished: a
# simulator just booted keeps the machine busy for minutes, which slowed a build
# after the boot on CI's runner, and a device that xcodebuild boots itself can
# still be starting up when the first test launches the app (boot-simulator.sh).
# The screenshots are exported after a failed run too, as far as it took them.
# A full run that passed is kept for REUSE (last-full-run.sh).
e2e: deps check-xcode
	@if [ -n '$(REUSE)' ] && [ -z '$(ONLY)' ] && \
	  bash .github/scripts/last-full-run.sh reuse $(LAST_RUN) '$(SCREENSHOTS)'; then exit 0; fi; \
	rm -rf '$(SCREENSHOTS)' $(RESULT) $(if $(ONLY),,$(LAST_RUN)); \
	commit=$$(bash .github/scripts/last-full-run.sh commit); \
	device=$$(bash .github/scripts/boot-simulator.sh --find '$(DEVICE)') || exit 1; \
	destination="platform=iOS Simulator,id=$$device"; \
	status=0; \
	$(XCODEBUILD) -destination "$$destination" build-for-testing || status=$$?; \
	if [ $$status -eq 0 ]; then \
	  $(if $(CLONES),,bash .github/scripts/boot-simulator.sh '$(DEVICE)' >/dev/null || exit 1;) \
	  $(XCODEBUILD) -destination "$$destination" -resultBundlePath $(RESULT) \
	    -retry-tests-on-failure -test-iterations 2 \
	    -test-timeouts-enabled YES -maximum-test-execution-time-allowance 120 $(PARALLEL) \
	    $(addprefix -only-testing:,$(ONLY)) test-without-building || status=$$?; \
	fi; \
	bash .github/scripts/export-screenshots.sh $(RESULT) '$(SCREENSHOTS)' || exit 1; \
	bash .github/scripts/retried-tests.sh $(RESULT); \
	if [ $$status -eq 0 ] && [ -z '$(ONLY)' ] && [ -n "$$commit" ]; then \
	  bash .github/scripts/last-full-run.sh keep $(LAST_RUN) "$$commit" '$(SCREENSHOTS)' $(RESULT); \
	fi; \
	exit $$status

## fmt: format every Swift file
fmt: deps
	swift format format --in-place --recursive --parallel App Core

## fingerprints: record the club's pages as they are now, all or those in PAGES
fingerprints: deps
	bash .github/scripts/club-pages.sh renew $(PAGES)

## sheet-for-check: write the sheet by which the User checks the Waters, all or those in WATERS
sheet-for-check: deps check-xcode
	@mkdir -p '$(dir $(SHEET))'
	$(CHECK_TOOL) sheet '$(DOCUMENT)' '$(SHEET)' $(WATERS)
	@echo 'The sheet for the Check is in $(SHEET)'

## enter-check: enter the User's Check of the Waters in WATERS, with today's date
# Only the User runs it (docs/setup.md, The User's Check of a Water).
enter-check: deps check-xcode
	$(CHECK_TOOL) enter '$(DOCUMENT)' $(WATERS)
