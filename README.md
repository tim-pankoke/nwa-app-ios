# nwa-app-ios

An unofficial iPhone app, in German, for members of the angling club [NWA](https://www.nwaev.de): the club's 60 waters on a map, and its news.

Each water has a pin in the colour of what is allowed there right now, or on another day you pick: closed, limited or open. A small mark on it says that the signs at the water decide too. Zoomed in, a river also has a line for each stretch, or one for each bank, in the same colours, and broken where fishing is closed. A search finds a water by its name or number, a satellite view shows paths and banks, and the map shows your own location once you allow it, which the app neither stores nor sends.

A tap on a water says why and until when, and lists the rules of the year, for each stretch and each bank where they differ, and the fish: which are in their closed season, from which size on they may be kept, and how many a day. For most lakes it also shows the club's depth map, loaded from its website when the lake is first opened, to zoom in on. A notice says while lures and dead bait are not allowed. Directions open in Apple Maps, and a link leads to the club's own page.

The tab "News" lists the club's news, read directly from its website, and opens each article in a layout for the phone.

The rules are in the app's own words, and entered for one year at a time, the first being 2027. In a year without rules the pins are grey, and the app says that it has none. All waters but the canals have their rules in the app, as [its first spec](docs/specs/0001-waters-map-and-news.md) describes. For the canals, where the regional association AVN makes the rules, the app says so and links to them. Where the club's sources disagree, the app says which one it follows. Each water also says when its rules were last checked against these sources, or that nobody has checked them yet. Wherever the app and the club's permit differ, the permit counts.

The rules and the fish are part of the app and need no network, and the news and depth maps it has loaded are kept for use without one. Corrected rules need no update of the app: it downloads the latest ones from this repo, and until then shows those it has.

At its first launch the app says that it is unofficial and that the permit counts. The page "Info" says so too, with the sources and what the app does with your data: it has no account, tracks nobody, and loads only from the club's website and GitHub, besides Apple's map.

## Development

You need Xcode in the version `.xcode-version` names, and `jq`.

| Command      | Does                                                                                       |
| ------------ | ------------------------------------------------------------------------------------------ |
| `make check` | the format lint, the unit tests, the app's build with warnings as errors, the script tests |
| `make e2e`   | the UI tests on an iPhone simulator; their screenshots land in `artifacts/e2e/`            |
| `make run`   | builds the app and launches it on the simulator                                            |
| `make fmt`   | formats the Swift code                                                                     |

The app's logic is the Swift package in `Core/`; `App/` holds the Xcode project with the SwiftUI app and its UI tests. The waters and their rules are in one document, `Core/Sources/NWACore/Resources/rule-book.v1.json`, which `make check` validates and every installed app downloads from `main`. Its part `openStreetMap` has a license of its own (see License). Open `App/NWA.xcodeproj` in Xcode. `docs/setup.md` has the steps to run the app on an iPhone, which needs iOS 26 or later.

Once a week, a workflow on GitHub compares the club's pages on which the rules rest with how they were before, and opens an issue that names those that have changed. It changes no rule: that takes a pull request. Whether a water's rules are right, only the maintainer checks and enters, as `docs/setup.md` describes.

## How the repo is worked on

A requirement becomes code through a pipeline of Claude Code skills and agents: an interview that settles the decisions, a spec, tickets, then one reviewed and simulator-verified pull request per ticket. `docs/agents/pipeline.md` describes it, and `CLAUDE.md` the conventions.

## License

No license: all rights reserved. You may read the code; it is not offered for reuse.

One part has a license of its own: the courses of the rivers, which are the part `openStreetMap` of `Core/Sources/NWACore/Resources/rule-book.v1.json`, come from [OpenStreetMap](https://www.openstreetmap.org/copyright). They are © OpenStreetMap contributors and available under the [Open Database License (ODbL) 1.0](https://opendatacommons.org/licenses/odbl/1-0/). They are cut at the ends of the club's waters and thinned out. A pond beside a river, and a side arm that has no course there, has a line drawn by hand through its outline in OpenStreetMap. The app credits OpenStreetMap on the map while it shows these lines, and on its page "Info".
