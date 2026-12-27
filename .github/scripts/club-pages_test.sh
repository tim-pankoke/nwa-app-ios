#!/usr/bin/env bash
# Tests club-pages.sh on an invented website, which a fake curl serves from
# files, so that nothing here reaches the network. The pages have the structure
# of the club's, but every Water, rule, order and date in them is made up.
# make check runs it.
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
source "$here/lib/testing.sh"

export SITE="$tmp/site"
mkdir -p "$SITE"

# The fake curl answers with $SITE/<page>.html, and like the real site, with an
# empty page for a Water it doesn't know and with its home page for any other
# address. $SITE/<page>.status holds the page's HTTP status where it isn't 200,
# and $SITE/<page>.down makes the page unreachable. Every load and every pause
# lands in $SITE/log.
cat >"$tmp/bin/curl" <<'FAKE'
#!/usr/bin/env bash
set -euo pipefail
out='' url='' agent=''
while [ $# -gt 0 ]; do
  case $1 in
    -o) out=$2; shift ;;
    --user-agent) agent=$2; shift ;;
    -w) [ "$2" = '%{http_code}' ] || { echo "fake curl: unsupported -w $2" >&2; exit 2; }; shift ;;
    --proto | --max-time | --retry | --retry-delay) shift ;;
    --silent | --show-error | --retry-connrefused) ;;
    https://*) url=$1 ;;
    *) echo "fake curl: unsupported: $1" >&2; exit 2 ;;
  esac
  shift
done
base='https://www.nwaev.de/index.php?section='
case $url in
  "${base}gew&gewaess="*) page=${url##*=} ;;
  "${base}gew_einz&nr="*"&gewaess="*) nr=${url#*nr=}; page=${url##*=}/${nr%%&*} ;;
  "$base"*) page=${url#"$base"} ;;
  *) echo "fake curl: unexpected address $url" >&2; exit 2 ;;
esac
echo "load $page as $agent" >>"$SITE/log"
[ ! -e "$SITE/$page.down" ] || { echo "curl: (7) Failed to connect" >&2; exit 7; }
if [ -e "$SITE/$page.html" ]; then cat "$SITE/$page.html"
elif [[ $page == */* ]]; then cat "$SITE/unknown-water.html"
else cat "$SITE/home.html"; fi >"$out"
if [ -e "$SITE/$page.status" ]; then cat "$SITE/$page.status"; else printf 200; fi
FAKE
cat >"$tmp/bin/sleep" <<'FAKE'
#!/usr/bin/env bash
echo "pause $1" >>"$SITE/log"
FAKE
chmod +x "$tmp/bin/curl" "$tmp/bin/sleep"

# framed <own part> <part beside it> prints a page of the site: both parts in
# their marks, and around them the ticker, the menu and the pictures.
ticker='Der Steg ist gesperrt'
framed() {
  cat <<HTML
<!DOCTYPE HTML PUBLIC "-//W3C//DTD HTML 4.01 Transitional//EN">
<html lang="de"><head><title>Invented club</title>
<script type="text/javascript">var Ueberschr = "$ticker";</script></head>
<body><div class="ticker">$ticker</div>
<ul><li><a href="index.php?section=gew&gewaess=still">Gew&auml;sser</a></li></ul>
<table><tr>
<!--Anfang LinkeSpalte-->
	<td align=left width=821>$1
		<!--Ende LinkeSpalte--></td>
		<!--Anfang RechteSpalte-->
 		<td width=201>$2
		<!--Ende RechteSpalte--></td>
	<!--Ende Inhalt--></tr></table></body></html>
HTML
}

# water <kind> <number> <name> <restrictions> <part beside it> writes a
# Water's page. The menu beside it links to the kind's Waters.
water() {
  mkdir -p "$SITE/$1"
  framed "<img src=\"trans.gif\"><div><i>[ GEW&Auml;SSER /  Kind $1 / $2 $3 ]</i></div><br />
<div class=\"txt11\"><b>Lage:</b><br />Musterstadt, Br&uuml;cke &quot;Am Beispiel&quot;<b>&nbsp;&nbsp;[ kein Gastkartengew&auml;sser ]</b><br />
<a href=\"$2.pdf\"><img src=\"karte.png\" title=\" Skizze anzeigen\"></a></div>
<div><b><u>Beschr&auml;nkungen:</u><br /></b></b>$4</div>" "${5:-}" >"$SITE/$1/$2.html"
}
# link <kind> <number> <name> prints the menu's link to a Water.
link() { echo "<div><a class=\"blau8\" href=\"index.php?section=gew_einz&Param=&nr=$2&gewaess=$1\">$2 $3</a><br /></div>"; }
# spot <kind> <number> <name> prints a Water on the map of a list, which holds
# its name in the area's title alone.
spot() { echo "<area shape=rect coords=\"1,2,3,4\" onmouseover=\"x()\"href=\"index.php?section=gew_einz&Param=&nr=$2&gewaess=$1\" title=\"$3\" alt=\"$3\"></a>"; }
# list <kind> <spots> writes a list of Waters.
list() { framed "<script>function x () { y.innerHTML = \"\"; }</script><i>[ GEW&Auml;SSER / Kind $1 ... ]</i><map>$2</map>" '' >"$SITE/$1.html"; }

# permit <date> writes the list of the Permit's PDFs; orders <text> <titles>
# writes the board's orders: the newest one's text, and beside it their titles.
permit() { framed "<i>[ NORMEN / Musterverein / Index ]</i><table><tr><td><a href=\"mass.pdf\">$1</a></td><td>Mindestma&szlig;e</td></tr></table>" '' >"$SITE/normen.html"; }
orders() { framed "<i>[ HOME / Weisungen / ... ]</i><div>$1</div>" "$2" >"$SITE/weisu.html"; }

# invented_site writes the whole site anew: five Waters, of which 903 is only
# in the menu beside the other still Waters, and on no list.
invented_site() {
  rm -rf "$SITE"
  mkdir -p "$SITE"
  ticker='Der Steg ist gesperrt'
  framed '<div>Weisungen</div><div>Neues vom Musterverein</div>' '<div>Termine</div>' >"$SITE/home.html"
  framed '<i>[ GEW&Auml;SSER /  Kind /  ]</i><b>Lage:</b><u>Beschr&auml;nkungen:</u>' '' >"$SITE/unknown-water.html"
  still_waters="$(link still 901 Mustersee)$(link still 902 Probeteich)$(link still 903 Beispielhafen)"
  list still "$(spot still 901 Mustersee)$(spot still 902 Probeteich)"
  list fliess "$(spot fliess 911 'M&uuml;hlbach (NDS)')"
  list kanal "$(spot kanal 921 Musterkanal)"
  permit 01.02.2025
  orders 'Am Mustersee sind Boote verboten.' '<div>[ 03.04.2025 ] <b>Boote</b></div>'
  water still 901 Mustersee 'Kein Zelt.<br />Vom 01.05. bis 31.05. gesperrt.' "$still_waters"
  water still 902 Probeteich '' "$still_waters"
  water still 903 Beispielhafen 'Nur am Kai.' "$still_waters"
  water fliess 911 'M&uuml;hlbach (NDS)' 'Nachts gesperrt.' "$(link fliess 911 'M&uuml;hlbach (NDS)')"
  water kanal 921 Musterkanal '' "$(link kanal 921 Musterkanal)"
}

export FINGERPRINTS="$tmp/fingerprints.tsv"
club_pages() { bash "$here/club-pages.sh" "$@" >"$tmp/stdout" 2>"$tmp/stderr"; }
# recorded prints the pages that have a fingerprint, on one line.
recorded() { grep -v '^#' "$FINGERPRINTS" | cut -f1 | tr '\n' ' '; }
loads() { grep '^load' "$SITE/log" | cut -d' ' -f2 | tr '\n' ' '; }

invented_site
check "renewing without a page named" club_pages renew
check "records the lists and every Water they or a menu link to" \
  test "$(recorded)" = 'fliess fliess/911 kanal kanal/921 normen still still/901 still/902 still/903 weisu '
check "loads each page once" test "$(loads | tr ' ' '\n' | sort | uniq -d | tr -d '\n')" = ''
check "one after another, with a pause between two" \
  test "$(cut -d' ' -f1 "$SITE/log" | tr '\n' ' ')" = "load$(printf ' pause load%.0s' $(seq 9)) "
check "under a name that says nothing of the app or its repo" \
  test "$(grep '^load' "$SITE/log" | sed 's/.* as //' | sort -u)" = 'page-check/1.0'
check "records each Water by its number and name" grep -qE $'^fliess/911\t[0-9a-f]{64}\t911 Mühlbach \\(NDS\\)$' "$FINGERPRINTS"
check "and no text of the club" fails grep -qE 'gesperrt|verboten|Kai|Lage' "$FINGERPRINTS"

# differs <line...>: comparing the pages finds exactly these differences, each
# as "<what> <page> <name>", in this order.
differs() {
  club_pages compare || return 1
  [ "$(cut -f1-3 "$tmp/stdout" | tr '\t' ' ')" = "$(printf '%s\n' "$@")" ]
}
unchanged() { club_pages compare && [ ! -s "$tmp/stdout" ]; }

check "an unchanged site differs in nothing" unchanged
check "nor does it in the next run" unchanged

# What stands around a page's own part.
sed -i.bak 's/Der Steg ist gesperrt/Der Steg ist wieder frei/' "$SITE"/*.html "$SITE"/*/*.html
check "another text in the ticker differs in nothing" unchanged
invented_site
framed '<div>Weisungen</div><div>Noch mehr Neues</div>' '<div>Andere Termine</div>' >"$SITE/home.html"
check "nor do news and dates of events on the home page" unchanged
sed -i.bak 's/902 Probeteich/902 Probesee/' "$SITE/still/901.html"
check "nor does another name in the menu beside a Water" unchanged

# The same text in other markup, with other spaces.
invented_site
water still 901 Mustersee '  <p class="neu">Kein <em>Zelt</em>.</p><!-- neu -->
  <style>p { color: red }</style>Vom&nbsp;01. 05. bis 31.05.  gesperrt.' "$still_waters"
water fliess 911 'Mühlbach (NDS)' 'Nachts gesperrt.'
check "other tags, comments, spaces and entities differ in nothing" unchanged

# Each page's own part.
invented_site
water still 901 Mustersee 'Kein Zelt.<br />Vom 01.05. bis 30.06. gesperrt.' "$still_waters"
check "a changed text of a Water is a changed page" differs 'changed still/901 901 Mustersee'
check "with the Water's address" \
  test "$(cut -f4 "$tmp/stdout")" = 'https://www.nwaev.de/index.php?section=gew_einz&nr=901&gewaess=still'
invented_site
water still 901 Mustersee 'Tiefe &lt; 3 m.<br />Kein Zelt.<br />Vom 01.05. bis 31.05. gesperrt.' "$still_waters"
check "so is an added sentence with a character that also starts a tag" differs 'changed still/901 901 Mustersee'
invented_site
sed -i.bak 's/ title=" Skizze anzeigen"//' "$SITE/still/901.html"
check "so is a sketch that is gone" differs 'changed still/901 901 Mustersee'
invented_site
list kanal "$(spot kanal 921 Musterkanal-Ost)"
check "a changed name on a list is a changed list" differs 'changed kanal The list of Canal Waters'
check "with the list's address" test "$(cut -f4 "$tmp/stdout")" = 'https://www.nwaev.de/index.php?section=gew&gewaess=kanal'
invented_site
permit 01.02.2026
check "a new date of the Permit's PDFs is a changed list" differs "changed normen The list of the Permit's PDFs"
check "with the list's address" test "$(cut -f4 "$tmp/stdout")" = 'https://www.nwaev.de/index.php?section=normen'
invented_site
orders 'Am Mustersee sind Boote verboten.' '<div>[ 05.06.2025 ] <b>Angeln am Kai</b></div><div>[ 03.04.2025 ] <b>Boote</b></div>'
check "a new title beside the newest Board order is a changed list" differs 'changed weisu The list of the Board orders'

# New pages.
invented_site
list fliess "$(spot fliess 911 'M&uuml;hlbach (NDS)')$(spot fliess 912 Probebach)"
water fliess 912 Probebach 'Nur mit einer Rute.'
check "a Water that comes onto a list is a new page, and the list has changed" \
  differs 'changed fliess The list of rivers and streams' 'new fliess/912 912 Probebach'
invented_site
water fliess 911 'M&uuml;hlbach (NDS)' 'Nachts gesperrt.' "$(link fliess 911 M)$(link fliess 912 Probebach)"
water fliess 912 '<b>@probe</b> *Bach* `x`_y &lt;br&gt; www.example.com' 'Nur mit einer Rute.'
check "so is one that only a menu links to, with a name that no issue takes for markup" \
  differs 'new fliess/912 912 probe Bach xy br wwwexamplecom'
rm "$SITE/fliess/912.html"
check "a link to a Water without a page is none" unchanged

# Missing pages.
invented_site
rm "$SITE/still/902.html"
check "a Water whose page is empty is a missing page" differs 'missing still/902 902 Probeteich'
check "with its address" \
  test "$(cut -f4 "$tmp/stdout")" = 'https://www.nwaev.de/index.php?section=gew_einz&nr=902&gewaess=still'
for status in 404 410; do
  invented_site
  echo "$status" >"$SITE/still/902.status"
  echo 'Not found' >"$SITE/still/902.html"
  check "so is one that answers with $status" differs 'missing still/902 902 Probeteich'
done
invented_site
rm "$SITE/weisu.html"
check "so is a list in whose place the home page comes" differs 'missing weisu The list of the Board orders'
invented_site
list still "$(spot still 902 Probeteich)"
sed -i.bak '/section=gew_einz/s/<div><a[^>]*nr=901[^>]*>[^<]*<.a><br .><.div>//' "$SITE"/still/*.html
check "a Water that no page links to any more is still looked at" differs 'changed still The list of lakes and ponds'

# Without any fingerprint, every page is new.
invented_site
mv "$FINGERPRINTS" "$tmp/kept"
check "without fingerprints" club_pages compare
check "every page is new" test "$(cut -f1 "$tmp/stdout" | sort | uniq -c | tr -s ' ')" = ' 10 new'
echo '# only a comment' >"$FINGERPRINTS"
check "as with a file that holds none" club_pages compare
check "of any page" test "$(cut -f1 "$tmp/stdout" | sort | uniq -c | tr -s ' ')" = ' 10 new'
check "and comparing writes no fingerprint" test "$(cat "$FINGERPRINTS")" = '# only a comment'
mv "$tmp/kept" "$FINGERPRINTS"

# A site that cannot be read is a failed run: no difference, and no change.
kept=$(cat "$FINGERPRINTS")
# unread <text>: comparing the pages fails and says so, without a difference,
# and renewing them fails and leaves the fingerprints as they were.
unread() {
  ! club_pages compare && [ ! -s "$tmp/stdout" ] && said "$1" &&
    ! club_pages renew && said "$1" && [ "$(cat "$FINGERPRINTS")" = "$kept" ]
}
invented_site
rm "$SITE/still/901.html" # which would be a difference
touch "$SITE/still.down"
check "a site that cannot be reached is a failed run" unread 'https://www.nwaev.de/index.php?section=gew&gewaess=still cannot be reached'
rm "$SITE/still.down"
touch "$SITE/kanal/921.down"
check "so is one that breaks off on its last page" unread 'nr=921&gewaess=kanal cannot be reached'
rm "$SITE/kanal/921.down"
for status in 500 503 302 403; do
  echo "$status" >"$SITE/fliess.status"
  check "so is a page that answers with $status" unread "gewaess=fliess answers with HTTP status $status"
done
rm "$SITE/fliess.status"
echo '<html><body>Wartungsarbeiten</body></html>' >"$SITE/normen.html"
check "so is something else than a page of the site" unread 'section=normen answers with something else than a page of the club'
: >"$SITE/normen.html"
check "so is an empty answer" unread 'section=normen answers with something else than a page of the club'
permit 01.02.2025
sed -i.bak '/<!--Ende LinkeSpalte-->/,$d' "$SITE/still/902.html"
check "so is a page that ends within its own part" unread 'nr=902&gewaess=still answers with something else than a page of the club'
invented_site
rm -r "${SITE:?}"/*/
check "so is a site with none of its Waters, as without its database" unread 'none of the 5 Waters has a page'
invented_site
rm "$SITE"/still/*.html "$SITE"/fliess/*.html
check "but one Water that is left shows that the others are gone" \
  differs 'missing fliess/911 911 Mühlbach (NDS)' 'missing still/901 901 Mustersee' 'missing still/902 902 Probeteich' 'missing still/903 903 Beispielhafen'

# Renewing some pages, as in a PR that updates the Rules of some Waters.
invented_site
water still 901 Mustersee 'Kein Zelt.' "$still_waters"
water still 902 Probeteich 'Nur mit einer Rute.' "$still_waters"
permit 01.02.2026
line() { grep "^$1$(printf '\t')" "$FINGERPRINTS"; }
before=$(line still/902)
rm "$SITE/log" 2>/dev/null || true
check "renewing two pages" club_pages renew still/901 normen still/901
check "loads these alone, each once" test "$(loads)" = 'still/901 normen '
check "keeps the fingerprint of every other page" test "$(line still/902)" = "$before"
check "whose difference stays one" differs 'changed still/902 902 Probeteich'
check "keeps the pages in their order" \
  test "$(recorded)" = 'fliess fliess/911 kanal kanal/921 normen still still/901 still/902 still/903 weisu '
rm "$SITE/still/901.html"
water fliess 912 Probebach 'Nur mit einer Rute.'
check "renewing a page that is gone and one that is new" club_pages renew still/901 fliess/912
check "drops the one and adds the other" \
  test "$(recorded)" = 'fliess fliess/911 fliess/912 kanal kanal/921 normen still still/902 still/903 weisu '

kept=$(cat "$FINGERPRINTS")
refused() { ! club_pages "$@" && [ "$(cat "$FINGERPRINTS")" = "$kept" ]; }
check "renewing a page that never was is refused" refused renew normen still/999
check "by its name" said 'there is no page still/999'
rm "$SITE/log"
for page in 901 still/ still/90x normen/1 nachr 'still/901&section=log'; do
  check "$page names no page" refused renew normen "$page"
done
check "and says which pages there are" \
  said 'usage: club-pages.sh compare | renew [still | fliess | kanal | normen | weisu | still/505 ...]'
check "before it loads any" test ! -e "$SITE/log"
check "an unknown command is refused" refused tidy
check "and so is none" refused
check "and a page for the comparison, which takes all" refused compare normen

# Renewing all pages takes in what differs, the pages that are gone too.
check "renewing all pages" club_pages renew
check "leaves out those that are gone" \
  test "$(recorded)" = 'fliess fliess/911 fliess/912 kanal kanal/921 normen still still/902 still/903 weisu '
check "and nothing differs then" unchanged

root=$(cd "$here/../.." && pwd)
# make -n prints the commands of make fingerprints without running them.
renews() { make -n -C "$root" fingerprints "$@" 2>/dev/null | grep -F 'club-pages.sh' | sed 's/ *$//'; }
check "make fingerprints renews all pages" test "$(renews)" = 'bash .github/scripts/club-pages.sh renew'
check "and with PAGES some of them" \
  test "$(renews PAGES='still/505 normen')" = 'bash .github/scripts/club-pages.sh renew still/505 normen'

# The fingerprints in the repo.
unset FINGERPRINTS
committed=$here/../club-pages.tsv
pages() { grep -v '^#' "$committed" | cut -f1; }
check "the repo keeps the fingerprints of the five lists" \
  test "$(pages | grep -v / | tr '\n' ' ')" = 'fliess kanal normen still weisu '
check "and of the spec's 60 Waters at least" test "$(pages | grep -c /)" -ge 60
check "each page once, in their order" test "$(pages)" = "$(pages | LC_ALL=C sort -u)"
check "each as its page, fingerprint and name, and nothing else" \
  test -z "$(grep -vE $'^(#.*|(still|fliess|kanal)/[0-9]+\t[0-9a-f]{64}\t[0-9]+ [^\t]{1,60}|[a-z]+\t[0-9a-f]{64}\tThe list of [^\t]+)$' "$committed")"

finish
