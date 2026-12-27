#!/usr/bin/env bash
# Tells the User which of the club's pages differ from their last known
# fingerprints: it opens an issue labelled needs-triage, or updates the one it
# opened before while that is still open. The issue names each page with its
# link, and holds no text of the club but the Waters' names. It changes no Rule.
#
# Usage: report-club-pages.sh <differences>
#   <differences> is the file with what `club-pages.sh compare` printed. Without
#   any difference in it, no issue is opened or changed.
# Env:   REPO (owner/name), GH_TOKEN (for gh)
# Needs: gh, jq
set -euo pipefail

differences=$1
: "${REPO:?}"
marker='<!-- club-pages -->'

if [ ! -s "$differences" ]; then
  echo "none of the club's pages differs"
  exit 0
fi

# named <what> <heading> prints the pages that are changed, new or missing.
named() {
  awk -F '\t' -v what="$1" -v heading="$2" '
    $1 != what { next }
    !found++ { printf "**%s**\n\n", heading }
    { printf "- [%s](%s)\n", $3, $4 }
    END { if (found) print "" }
  ' "$differences"
}

compose() {
  cat <<MARKDOWN
$marker
These pages of the club differ from their last known fingerprints in \`.github/club-pages.tsv\`:

$(named changed Changed; named new New; named missing Missing)

Compare the Rules that rest on them with the pages. Then renew the fingerprints of the pages you compared, in the same PR as the Rule book where a Rule changes:

    make fingerprints PAGES='$(cut -f2 "$differences" | LC_ALL=C sort | paste -sd ' ' -)'

The next weekly check writes this text anew while the issue is open, so notes belong in the comments.
MARKDOWN
}
body=$(compose)

# Anybody may open an issue with the marker in it, so the author counts too.
open=$(gh api --paginate "repos/$REPO/issues?state=open&per_page=100" |
  jq -rn --arg marker "$marker" '[inputs[] | select(.user.login == "github-actions[bot]")
    | select(.body // "" | startswith($marker)) | .number] | min // empty')
if [ -n "$open" ]; then
  jq -n --arg body "$body" '{body: $body}' |
    gh api --method PATCH "repos/$REPO/issues/$open" --input - >/dev/null
  echo "updated issue #$open"
else
  number=$(jq -n --arg title "The club's pages have changed" --arg body "$body" \
    '{title: $title, body: $body, labels: ["needs-triage"]}' |
    gh api --method POST "repos/$REPO/issues" --input - | jq .number)
  echo "opened issue #$number"
fi
