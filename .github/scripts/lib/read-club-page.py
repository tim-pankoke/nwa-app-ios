#!/usr/bin/env python3
"""Reads a page of the club's website for club-pages.sh.

Usage: read-club-page.py <page> <the page's HTML on stdin

<page> is a page as club-pages.sh names it, such as still or still/505. The
first line it prints is the fingerprint of the page's own text, a tab and the
page's name. It prints "missing" and a tab instead where the site answered, but
not with this page: it has an empty page for a Water it doesn't know, and its
home page for every other address it doesn't know. Each further line is the page
of a Water that the page links to, in its own part or beside it.

It exits 1 where the marks around the own part of every page of the site are
not there, since what answered is then not the club's site as we know it.

The own text is what a reader sees or is told in the page's own part: the text
and the titles of its links and pictures, which hold the names of the Waters on
the lists. Spaces, tags, comments, scripts and the spelling of a character as
an entity don't count. The tags are found with regular expressions and not with
html.parser, whose reading of broken HTML, which the site has, differs between
versions of Python: a fingerprint made on the Mac has to hold on GitHub's
runner.
"""

import hashlib
import html
import re
import sys

# The kinds of Waters, each with the name of its list.
KINDS = {
    "still": "The list of lakes and ponds",
    "fliess": "The list of rivers and streams",
    "kanal": "The list of Canal Waters",
}
# Each list: how the heading of its page starts, and the list's name. A Water's
# page names itself in its heading, such as "[ GEWÄSSER / Stillgewässer / 505 Alfsee ]".
LISTS = {
    **{kind: (r"\[ ?GEWÄSSER ?/", name) for kind, name in KINDS.items()},
    "normen": (r"\[ ?NORMEN ?/", "The list of the Permit's PDFs"),
    "weisu": (r"\[ ?HOME ?/ ?Weisungen ?/", "The list of the Board orders"),
}
WATER = r"\[ ?GEWÄSSER ?/[^]/]*/ ?([0-9]+) ([^]]*)\]"


def column(source, side):
    """The part of the page between the marks of one of its two columns."""
    found = re.search(f"<!--Anfang {side}Spalte-->(.*?)<!--Ende {side}Spalte-->", source, re.S)
    if not found:
        sys.exit(f"the mark <!--Anfang {side}Spalte--> or <!--Ende {side}Spalte--> is not there")
    return found.group(1)


def titles(tag):
    """The texts of a tag's title and alt, each once."""
    found = re.findall(r"""\b(?:title|alt)\s*=\s*(?:"([^"]*)"|'([^']*)')""", tag.group(0), re.I)
    return " ".join(["", *sorted({double or single for double, single in found}), ""])


def text(source):
    """The text of a part of a page, with one space for each run of them."""
    source = re.sub(r"<!--.*?-->|<(script|style)\b.*?</\1\s*>", " ", source, flags=re.S | re.I)
    source = re.sub(r"</?[a-z][^>]*>", titles, source, flags=re.I)
    return " ".join(html.unescape(source).split())


def find_name(page, own):
    """The page's name, or None where the own text is not that of this page."""
    if page in LISTS:
        heading, name = LISTS[page]
        return name if re.search(heading, own) else None
    heading = re.search(WATER, own)
    if not heading or heading.group(1) != page.split("/")[1]:
        return None
    # The name goes into an issue, where what the site sends must stay plain
    # text: no markup, mention or link.
    plain = re.sub(r"[^\w ()-]|_", "", heading.group(2))
    return f"{heading.group(1)} {plain[:60]}".strip()


def linked_waters(source):
    """The pages of the Waters that the page links to, each once."""
    links = (dict(re.findall(r"(\w+)=(\w*)", href)) for href in re.findall(r"""\bhref\s*=\s*["']([^"']*)""", source))
    return dict.fromkeys(
        f"{link['gewaess']}/{link['nr']}"
        for link in links
        if link.get("section") == "gew_einz"
        and link.get("gewaess") in KINDS
        and re.fullmatch("[0-9]+", link.get("nr", ""))
    )


page = sys.argv[1]
sys.stdout.reconfigure(encoding="utf-8")
source = sys.stdin.buffer.read().decode("utf-8", "replace")
own = text(column(source, "Linke"))
if page == "weisu":
    # The list of the orders stands beside the newest order.
    own += text(column(source, "Rechte"))
name = find_name(page, own)
if name is None:
    print("missing", "", sep="\t")
else:
    print(hashlib.sha256("".join(own.split()).encode()).hexdigest(), name, sep="\t")
print(*linked_waters(source), sep="\n")
