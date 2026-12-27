#!/usr/bin/env bash
# Tests what the User needs to check a Water (docs/setup.md): the two make
# targets, on a copy of the Rule book's document, so that no Check gets into the
# repo's own, and the docs. What the commands write is tested in Core/. make check
# runs it.
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
source "$here/lib/testing.sh"
root=$(cd "$here/../.." && pwd)

document=$tmp/rule-book.json
cp "$root/Core/Sources/NWACore/Resources/rule-book.v1.json" "$document"
cp "$document" "$tmp/before.json"

# run <target> [<variable>=<value>...] runs the make target on the copy.
run() {
  make --no-print-directory -C "$root" "$@" DOCUMENT="$document" SHEET="$tmp/new/sheet.md" \
    >"$tmp/stdout" 2>"$tmp/stderr"
}
unchanged() { cmp -s "$tmp/before.json" "$document"; }
# headings: the numbers of the Waters in the sheet, each followed by a space.
headings() { sed -nE 's/^## ([0-9]+) .*/\1 /p' "$tmp/new/sheet.md" | tr -d '\n'; }
sheet_has() { [ "$(headings)" = "$1" ]; }

check "make sheet-for-check writes the sheet for the Waters in WATERS" \
  run sheet-for-check WATERS='505 142'
check "and for no other" sheet_has '142 505 '
check "it says where the sheet is" printed "$tmp/new/sheet.md"
check "and leaves the document as it is" unchanged

check "make enter-check without WATERS fails" fails run enter-check
check "and asks for the numbers" said 'Name the Waters by their numbers'
check "a number that no Water has fails too" fails run enter-check WATERS='505 999'
check "with its reason" said '999 is no Water of the Rule book'
check "neither changes the document" unchanged

check "make enter-check enters a Check of the Waters in WATERS" run enter-check WATERS='505 142'
run sheet-for-check WATERS='505 142'
check "which the sheet then dates" test "$(grep -c '^Regeln zuletzt geprüft am ' "$tmp/new/sheet.md")" -eq 2
run sheet-for-check WATERS=unchecked
check "WATERS=unchecked limits the sheet to the others" fails grep -qE '^## (142|505) ' "$tmp/new/sheet.md"

# The docs: the steps, and who takes them.
checking=$(titled "$root/docs/setup.md" "The User's Check of a Water")
for target in sheet-for-check enter-check; do
  check "docs/setup.md has the step make $target" grep -qF "make $target" <<<"$checking"
done
check "and the fingerprints of the pages compared" \
  grep -qF "make fingerprints PAGES='still/505 still/720'" <<<"$checking"
check "and the PR at its end" grep -qF 'gh pr create' <<<"$checking"
check "CLAUDE.md says that agents never enter a Check" \
  grep -qF 'Agents never enter a Check' "$root/CLAUDE.md"

finish
