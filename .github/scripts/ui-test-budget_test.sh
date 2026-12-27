#!/usr/bin/env bash
# Fails when the app has more UI tests than its budget. Each launches the app
# and takes many times as long as a unit test, and every ticket runs them all,
# so they stay a few journeys, one per main flow (docs/agents/pipeline.md, UI
# tests stay few). Over the budget, merge journeys or move what a unit test
# can prove to Core/. Only the User raises it. make check runs it.
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
source "$here/lib/testing.sh"

budget=12

# ui_tests <dir> prints how many test methods the Swift files in it hold.
ui_tests() { find "$1" -name '*.swift' -exec cat {} + | grep -cE '^[^/]*func test[A-Za-z0-9_]*\(' || true; }

mkdir "$tmp/tests"
printf 'final class A: XCTestCase {\n  func testOne() {}\n  @MainActor func testTwo() async throws {}\n  // func testOff() {}\n  func helper() {}\n}\n' >"$tmp/tests/A.swift"
check "it counts the test methods, not helpers or comments" test "$(ui_tests "$tmp/tests")" -eq 2

count=$(ui_tests "$here/../../App/NWAUITests")
check "the app has UI tests" test "$count" -gt 0
check "the $count UI test(s) are within the budget of $budget" test "$count" -le "$budget"

finish
