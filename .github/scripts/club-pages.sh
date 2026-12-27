#!/usr/bin/env bash
# Watches the club's pages on which the Rules rest: the three lists of Waters,
# the page of each Water, the list of the Permit's PDFs and the list of the
# Board orders. For each it compares a fingerprint of the page's own text
# (lib/read-club-page.py) with the one kept in .github/club-pages.tsv, which
# holds no text of the club but the Waters' names.
#
# Usage:
#   club-pages.sh compare
#     prints each page that differs, one a line: "changed", "new" or
#     "missing", the page, its name and its address, separated by tabs. It
#     prints nothing where none does, and changes no fingerprint.
#   club-pages.sh renew [<page>...]
#     records the fingerprints of these pages, or of all: every list, every
#     Water with a fingerprint, and every Water that one of these pages links
#     to. Whoever updates the Rule book runs it in the same PR. A page that is
#     gone loses its fingerprint.
# A <page> is still, fliess or kanal, the lists of lakes, rivers and Canal
# Waters; normen, the list of the PDFs; weisu, the list of the orders; or a
# Water by its list and number, such as still/505.
# Env:   FINGERPRINTS (optional; the tests point it at a file of their own)
# Needs: curl, python3
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
fingerprints=${FINGERPRINTS:-$here/../club-pages.tsv}
site=https://www.nwaev.de/index.php
# The kinds of Waters, each of which has a list, and all the lists, as
# alternatives in a regular expression. lib/read-club-page.py knows how the
# page of each reads, so a new one goes there too.
kinds='still|fliess|kanal'
lists="$kinds|normen|weisu"

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
# The lines of the fingerprints: page, fingerprint and name.
: >"$work/recorded"
[ ! -f "$fingerprints" ] || awk '!/^#/' "$fingerprints" >"$work/recorded"

# address <page> prints where the page is.
address() {
  if [[ $1 == */* ]]; then
    echo "$site?section=gew_einz&nr=${1#*/}&gewaess=${1%/*}"
  elif [[ $1 =~ ^($kinds)$ ]]; then
    echo "$site?section=gew&gewaess=$1"
  else
    echo "$site?section=$1"
  fi
}

fail() {
  echo "club-pages: $1" >&2
  exit 1
}

# load <page> loads the page and adds its line to $work/loaded: the page, its
# fingerprint or "missing", and its name. $work/links gets the Waters it links
# to. It pauses before each page but the first, to go easy on the club's site,
# and ends the run where the site can't be read.
load() {
  local address status
  address=$(address "$1")
  [ ! -e "$work/loaded" ] || sleep 1
  status=$(curl --silent --show-error --user-agent page-check/1.0 --proto =https --max-time 30 \
    --retry 3 --retry-delay 5 --retry-connrefused -o "$work/html" -w '%{http_code}' "$address") ||
    fail "$address cannot be reached"
  case $status in
    200)
      python3 "$here/lib/read-club-page.py" "$1" <"$work/html" >"$work/read" ||
        fail "$address answers with something else than a page of the club"
      ;;
    404 | 410) printf 'missing\t\n' >"$work/read" ;;
    *) fail "$address answers with HTTP status $status" ;;
  esac
  printf '%s\t%s\n' "$1" "$(head -n 1 "$work/read")" >>"$work/loaded"
  tail -n +2 "$work/read" >"$work/links"
}

# load_all loads the lists, each page with a fingerprint, and each Water that
# one of them links to. The club gives up one Water, not all at once: a site
# that has none of them is in trouble, and ends the run too.
load_all() {
  local next=1 page
  { tr '|' '\n' <<<"$lists"; cut -f1 "$work/recorded"; } | awk '!seen[$0]++' >"$work/queue"
  while page=$(sed -n "${next}p" "$work/queue") && [ -n "$page" ]; do
    load "$page"
    awk 'NR == FNR { queued[$0]; next } $0 != "" && !($0 in queued)' "$work/queue" "$work/links" >"$work/more"
    cat "$work/more" >>"$work/queue"
    next=$((next + 1))
  done
  awk -F '\t' '$1 ~ "/" && $2 != "missing" { there = 1 } END { exit !there }' "$work/loaded" ||
    fail "none of the $(grep -c '^[a-z]*/' "$work/loaded") Waters has a page"
}

usage() {
  echo "usage: club-pages.sh compare | renew [${lists//|/ | } | still/505 ...]" >&2
  exit 2
}

command=${1:-}
[ $# -eq 0 ] || shift
for page; do
  [[ $page =~ ^($lists)$ || $page =~ ^($kinds)/[0-9]+$ ]] || usage
done

case $command in
  compare)
    [ $# -eq 0 ] || usage
    load_all
    # A page without a fingerprint that is missing is a dead link of the site.
    awk -F '\t' -v OFS='\t' '
      FILENAME == ARGV[1] { fingerprint[$1] = $2; name[$1] = $3; next }
      $2 == "missing" { if ($1 in fingerprint) print $2, $1, name[$1]; next }
      !($1 in fingerprint) { print "new", $1, $3; next }
      $2 != fingerprint[$1] { print "changed", $1, $3 }
    ' "$work/recorded" "$work/loaded" | LC_ALL=C sort |
      while IFS=$'\t' read -r what page name; do
        printf '%s\t%s\t%s\t%s\n' "$what" "$page" "$name" "$(address "$page")"
      done
    ;;
  renew)
    if [ $# -eq 0 ]; then
      load_all
    else
      while IFS= read -r page; do
        load "$page"
        if grep -q '^missing' "$work/read" && ! cut -f1 "$work/recorded" | grep -xF "$page" >/dev/null; then
          fail "there is no page $page"
        fi
      done < <(printf '%s\n' "$@" | awk '!seen[$0]++')
    fi
    {
      echo "# The last known fingerprint of each of the club's pages. make fingerprints writes this file, nobody by hand."
      {
        # The pages it didn't load keep their lines.
        awk -F '\t' 'FILENAME == ARGV[1] { loaded[$1]; next } !($1 in loaded)' "$work/loaded" "$work/recorded"
        awk -F '\t' '$2 != "missing"' "$work/loaded"
      } | LC_ALL=C sort
    } >"$work/fingerprints"
    cat "$work/fingerprints" >"$fingerprints"
    ;;
  *) usage ;;
esac
echo "club-pages: loaded $(grep -c . "$work/loaded") pages in $SECONDS s" >&2
