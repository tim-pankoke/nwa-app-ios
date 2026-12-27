#!/usr/bin/env bash
# Tests report-club-pages.sh against a fake `gh api` that keeps the issues in a
# JSON file (lib/fake-gh.sh), and the workflow that runs it. The Waters are
# invented. make check runs it.
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
root=$(cd "$here/../.." && pwd)
source "$here/lib/testing.sh"
source "$here/lib/fake-gh.sh"
export REPO=example-owner/example-repo

issues=$tmp/gh/issues.json
site='https://www.nwaev.de/index.php?section'
# difference <what> <page> <name> <address> adds one, as club-pages.sh prints it.
difference() { printf '%s\t%s\t%s\t%s\n' "$@" >>"$tmp/differences"; }
report() { bash "$here/report-club-pages.sh" "$tmp/differences" >"$tmp/stdout" 2>"$tmp/stderr"; }
issue_count() { jq length "$issues"; }
# body <number> prints an issue's body; has <number> <line> tells whether it
# holds exactly this line.
body() { jq -r --argjson number "$1" '.[] | select(.number == $number) | .body' "$issues"; }
has() { grep -qxF -- "$2" <<<"$(body "$1")"; }
# edit <filter> changes the issues as somebody does on GitHub.
edit() { jq "$1" "$issues" >"$issues.new" && mv "$issues.new" "$issues"; }

: >"$tmp/differences"
check "no difference" report
check "opens no issue" test "$(issue_count)" = 0

difference changed fliess/911 '911 Mühlbach (NDS)' "$site=gew_einz&nr=911&gewaess=fliess"
difference changed normen "The list of the Permit's PDFs" "$site=normen"
difference missing still/902 '902 Probeteich' "$site=gew_einz&nr=902&gewaess=still"
difference new still/903 '903 Beispielhafen' "$site=gew_einz&nr=903&gewaess=still"
check "differences" report
check "open one issue" test "$(issue_count)" = 1
check "labelled needs-triage" test "$(jq -r '.[0].labels | map(.name) | join(" ")' "$issues")" = needs-triage
check "with a title" test "$(jq -r '.[0].title' "$issues")" = "The club's pages have changed"
check "with the marker that later runs find it by" test "$(body 1 | head -n 1)" = '<!-- club-pages -->'
check "it names a changed page with its Water and link" \
  has 1 "- [911 Mühlbach (NDS)]($site=gew_einz&nr=911&gewaess=fliess)"
check "and a changed list" has 1 "- [The list of the Permit's PDFs]($site=normen)"
check "under what happened to each" \
  test "$(body 1 | grep -E '^(\*\*|- )' | sed 's/(http.*//' | tr '\n' ' ')" = \
  "**Changed** - [911 Mühlbach (NDS)] - [The list of the Permit's PDFs] **New** - [903 Beispielhafen] **Missing** - [902 Probeteich] "
check "and gives the command that renews their fingerprints" \
  has 1 "    make fingerprints PAGES='fliess/911 normen still/902 still/903'"
check "and says that the next weekly check writes it anew" \
  has 1 'The next weekly check writes this text anew while the issue is open, so notes belong in the comments.'
check "the run says which issue it wrote" printed 'opened issue #1'

# The next week, the issue is still open, and the User has triaged it.
edit '.[0].labels = [{name: "ready-for-agent"}]'
: >"$tmp/differences"
difference changed weisu 'The list of the Board orders' "$site=weisu"
check "other differences while the issue is open" report
check "open no other" test "$(issue_count)" = 1
check "but update it" has 1 "- [The list of the Board orders]($site=weisu)"
check "in place of what it named before" fails grep -qF Probeteich <<<"$(body 1)"
check "without a heading for what did not happen" test "$(body 1 | grep -c '^\*\*')" = 1
check "and leave its labels to the User" \
  test "$(jq -r '.[0].labels | map(.name) | join(" ")' "$issues")" = ready-for-agent
check "the run says which issue it wrote" printed 'updated issue #1'

before=$(cat "$issues")
: >"$tmp/differences"
report
check "no difference leaves the open issue as it is" test "$(cat "$issues")" = "$before"

# Once it is closed, the next differences open another.
edit '.[0].state = "closed"'
difference changed still/901 '901 Mustersee' "$site=gew_einz&nr=901&gewaess=still"
report
check "a closed issue stays closed, and another is opened" test "$(jq -r 'map(.state) | join(" ")' "$issues")" = 'closed open'

# Anybody may open an issue in a public repo, with any text.
edit 'map(.state = "closed") + [{number: 3, state: "open", title: "x", body: "<!-- club-pages -->\nMine", labels: [], user: {login: "someone"}},
  {number: 4, state: "open", title: "x", body: null, labels: [], user: {login: "github-actions[bot]"}}]'
report
check "an issue of somebody else with the marker is left alone" has 3 Mine
check "and one of the workflows without a text" test "$(body 4)" = null
check "for one of its own" has 5 "- [901 Mustersee]($site=gew_einz&nr=901&gewaess=still)"

# The workflow that runs both scripts.
workflow=$root/.github/workflows/club-pages.yml
keys() { grep -oE '^  [a-z_-]+:' <<<"$1" | tr -d ' :' | tr '\n' ' '; }
check "the workflow runs by schedule and by hand" \
  test "$(keys "$(block "$workflow" 'on:')")" = 'schedule workflow_dispatch '
crons=$(grep -oE "cron: '[^']*'" "$workflow" | cut -d"'" -f2)
check "once a week, on one day and at one time, and not on the full hour" \
  grep -qxE '([1-9]|[1-5][0-9]) ([0-9]|1[0-9]|2[0-3]) \* \* [0-6]' <<<"$crons"
check "it may read the repo and write issues, and nothing else" \
  test "$(grep -A3 '^ *permissions:' "$workflow" | tr -s ' \n' ' ')" = 'permissions: contents: read issues: write '
job=$(block "$workflow" '  compare:')
check "it compares the pages, then reports what differs" test "$(runs "$job")" = \
  "$(printf '%s\n' 'bash .github/scripts/club-pages.sh compare >"$RUNNER_TEMP/differences.tsv"' 'bash .github/scripts/report-club-pages.sh "$RUNNER_TEMP/differences.tsv"')"
check "with the token for the report alone" \
  test "$(grep -E 'run:|GH_TOKEN' <<<"$job" | sed -E 's/^ *(run: .*(club-pages)\.sh.*|(GH_TOKEN).*)$/\2\3/' | tr '\n' ' ')" = 'club-pages club-pages GH_TOKEN '

# The docs: how to switch the workflow on again, and how to renew fingerprints.
weekly=$(titled "$root/docs/setup.md" "The weekly check of the club's pages")
check "docs/setup.md says when GitHub switches the workflow off" grep -qF '60 days without activity' <<<"$weekly"
check "and how to switch it on again" grep -qF 'gh workflow enable club-pages.yml' <<<"$weekly"
check "CLAUDE.md says how to renew the fingerprints" grep -qF '`make fingerprints`' "$root/CLAUDE.md"
check "and that whoever updates the Rule book does so in the same PR" \
  grep -qE 'updates the Rule book.*make fingerprints.*same PR' "$root/CLAUDE.md"

finish
