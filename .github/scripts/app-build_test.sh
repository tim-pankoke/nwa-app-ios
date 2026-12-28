#!/usr/bin/env bash
# Tests what the app is built as: in German, for the iPhone alone, upright, with
# the User's location only while in use, and without the UI tests' launch
# arguments in a release build. make check runs it.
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

# What the system says where it asks the User for the location, in a release and in
# the debug build that make run launches.
ends_with() { [[ $1 == *"$2" ]]; }
for build in "$settings" "$(app_settings "$root" Debug)"; do
  configuration=$(setting "$build" CONFIGURATION)
  location=$(setting "$build" INFOPLIST_KEY_NSLocationWhenInUseUsageDescription)
  check "it says what the location is for: $configuration" \
    grep -qF 'an welchem Gewässer' <<<"$location"
  check "and that the app neither stores nor sends it: $configuration" \
    ends_with "$location" ' Die App speichert und sendet den Standort nicht.'
done
# Apple learns roughly where the User is, since its map loads the area around the
# location. So no text may say that the location never leaves the phone.
check "no text says that the location stays on the phone" \
  fails grep -rqE '(verlässt nie das|bleibt auf dem) Telefon|never leaves the phone' \
  "$root/App/NWA" "$root/App/NWA.xcodeproj" "$root/Core/Sources" "$root/README.md"
check "it asks for it while in use only" fails grep -q 'INFOPLIST_KEY_NSLocationAlways' <<<"$settings"
# Only the system's map knows the location: the app's own code reads none, so it
# can neither store nor send it. A camera of the map counts as a read too, since
# its centre is the location once the map has moved there.
# `location(in:)` is none: a gesture says by it where on a view the finger is.
reads_location() {
  grep -rqE 'CLLocation\b|CLLocationUpdate|CLMonitor|didUpdateLocations|(start|request)[A-Za-z]*Location|\.location([^A-Za-z0-9_(]|$)|UserLocation\b|userLocation\.|MapCamera\b|centerCoordinate' "$@"
}
for read in 'manager.startUpdatingLocation()' 'manager.location?.coordinate' \
  'UserAnnotation { $0.location }' 'let center = $0.camera.centerCoordinate' \
  '@State private var camera: MapCamera?'; do
  printf '%s\n' "$read" >"$tmp/reads.swift"
  check "a read of the location is found: $read" reads_location "$tmp/reads.swift"
done
printf '%s\n' 'let point = tap.location(in: imageView)' >"$tmp/reads.swift"
check "where a finger is on a view is none" fails reads_location "$tmp/reads.swift"
check "the app's code reads no location" fails reads_location "$root/App/NWA" "$root/Core/Sources"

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
