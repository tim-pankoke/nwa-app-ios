#!/usr/bin/env bash
# Tests what the app is built as: in German, for the iPhone alone, upright, and
# without the UI tests' launch arguments in a release build. make check runs it.
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
source "$here/lib/testing.sh"
root=$(cd "$here/../.." && pwd)

settings=$(app_settings "$root" Release)
# is <setting> <value>: xcodebuild reports that value for the app.
is() { [ "$(setting "$settings" "$1")" = "$2" ]; }
# The system's own texts in the app, such as those on the map, follow it.
check "the app's language is German" is DEVELOPMENT_LANGUAGE de
check "it is for the iPhone alone" is TARGETED_DEVICE_FAMILY 1
check "it stays upright" is INFOPLIST_KEY_UISupportedInterfaceOrientations UIInterfaceOrientationPortrait

# LaunchArguments, in Core/Sources/NWACore/Launch.swift, replaces the app's
# clock, network, storage and Rule book for the UI tests.
swift build --package-path "$root/Core" --scratch-path "$tmp/build" -c release >"$tmp/stdout" 2>&1 ||
  cat "$tmp/stdout" >&2
# built <type>: the release build of the package holds a type of that name, as
# Swift writes it into a build, with its length in front.
built() { find "$tmp/build" -name '*.o' -exec strings -a {} + | grep -F "$1" >/dev/null; }
check "a release build holds the launch" built 6Launch
check "but not the UI tests' launch arguments" fails built 15LaunchArguments
check "which the package's sources define" \
  grep -q 'struct LaunchArguments' "$root/Core/Sources/NWACore/Launch.swift"

finish
