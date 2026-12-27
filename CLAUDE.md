# nwa-app-ios

"NWA", an unofficial iPhone app, in German, for members of the angling club NWA (nwaev.de). It has two tabs. "Karte" is a map with the club's 60 Waters, each in the colour of its Status. A tap on one opens its sheet, with the Status and the Rules of the year, by Stretch and Bank where they differ, the fish that may be kept, directions and the club's page. The User can pick another day of a Season, which the map and an open Water then show until one tap returns to today. "News" is the list of the club's News items, where a tap on one opens its Article. All lakes and ponds have their Rules, but not yet all rivers. Theirs follow with the tickets of its first spec, `docs/specs/0001-waters-map-and-news.md`. An earlier Expo app, `tim-pankoke/nwa-app`, is a reference, not a specification.

The repo is public. Write code, docs, issues, PRs and commit messages for the public.

## Docs

- `GLOSSARY.md`: the app's language. Use its terms in code, tests, issues and PRs.
- `docs/adr/`: decisions that are hard to reverse.
- `docs/specs/`: approved specs, one per feature.
- `docs/grilling/`: the interview that produced each spec.
- `docs/research/`: sourced facts. Check here before searching the web again.
- `docs/setup.md`: the steps only the User can do, and what is not set up yet.
- `docs/agents/`: the pipeline, and how agents use the issue tracker, the triage labels and the domain docs.

## Commands

The toolchain is Xcode alone, in the version `.xcode-version` pins, with jq and gh for the scripts. The one Python script among them needs only the `python3` that comes with Xcode. `make check` and `make e2e` fail on another Xcode and say which to select.

- `make check`: every static check and unit test: `swift format lint --strict` on `App/` and `Core/`, `swift test` in `Core/`, which also validates the Rule book's document, the build of the app and its UI tests for the simulator with warnings as errors, and the `*_test.sh` in `.github/scripts/`. It needs no simulator device.
- `make e2e`: the UI tests in `App/NWAUITests/`, on the simulator `DEVICE` (default `iPhone 17`) at the newest iOS it is installed with.
  - A full run tests on `WORKERS` (default 4) clones of it at once, which xcodebuild makes, boots and removes. A run with `ONLY=NWAUITests/<class>[/<method>]`, which runs only those tests and takes several, separated by spaces, or with `WORKERS=1`, tests on `DEVICE` itself, which `.github/scripts/boot-simulator.sh` boots after the build.
  - A test that runs longer than 2 minutes fails. A failed test runs once more, and passes when its retry does. `.github/scripts/retried-tests.sh` then names it: it depends on timing, the date or the order of the tests, a bug in the test to fix at its source.
  - Each screenshot a test keeps with `screenshot("<name>")` in its last attempt lands in `artifacts/e2e/<name>.png`. `SCREENSHOTS=<dir>` puts them elsewhere, and `BUILD_DIR=<dir>` keeps a second run at the same time apart.
  - A full run that passes in a worktree with no change that git sees is kept for its commit, and `REUSE=1` hands over its screenshots in place of running the tests again on that commit (`.github/scripts/last-full-run.sh`).
- `make fmt`: formats every Swift file with `swift format`.
- `make fingerprints`: loads the club's pages from nwaev.de, in about a minute and a half, and records their fingerprints in `.github/club-pages.tsv`; `PAGES='still/505 normen'` does so for these pages alone. `bash .github/scripts/club-pages.sh compare` only prints which pages differ.
- `make build`: builds the app for the simulator.
- `make run`: builds the app, and installs and launches it on the device `make e2e` tests on, booted the same way.
- `make deps`: switches on the git hooks in `.githooks/`. Every target above runs it.

## Code layout

- `Core/`: the Swift package `NWACore`, which holds the app's logic, with Swift Testing tests in `Tests/`. It builds for iOS and macOS, so `swift test` runs it on the Mac without a simulator (ADR 0002).
  - **The Rule book's document** is `Core/Sources/NWACore/Resources/rule-book.v1.json`: the Rule books by Season, with their Waters and the Rules of each, and the General Rules on the fish and on predators. A Water without `rules` is one whose Rules nobody has entered yet, and its pin is grey; one that has none of its own gets an empty list. The document is part of the app, and installed apps will download it from that very path on `main` (ADR 0003), so it never moves; an incompatible format gets a file of its own, `rule-book.v<format>.json`. Every change raises its `version` to one above the version on `main`, and `rule-book-version_test.sh` fails where it is not above the `origin/main` last fetched. `RuleBookValidation` finds its faults, and `make check` fails with each of them, by Season, number and name of the Water. A document that cannot be read, such as for a Rule with a date that is in no year, an unknown kind or no source, fails with its first error alone, which names the Water but not the Season.
  - **A Rule in the document** has a `text` in German, which leaves out when it holds; a `kind`, which is `ban`, `rods-and-bait`, `boats`, `access` or `other` (`GLOSSARY.md`, Rule kind); and a `source`, an HTTPS address. Where they apply, it has `periods`, each with its first day `from` and its last day `to` as `MM-DD`, which may be in the next year, as a season for boats is at 740; `weekdays`, such as `tuesday`; `"atNight": true` where it holds from sunset to sunrise only, within its periods and weekdays; `"onSite": true` for an On-site Rule; and a `note` in German where the sources disagree, and only there, which says how and which one the app follows. Where it does not hold for the whole Water, it has the names of its `stretches`, its `banks`, or both; `banks` alone means these Banks of each Stretch. A `ban` closes all it holds for, so a Rule that forbids fishing only beside the Water, such as at another one, is `other`, as at 734 and 735, or at the basin beside 505; it is a `ban` where the Water itself is closed all year, as 736 is. A closed part that only signs show, as at 727 and 760, is a `ban` with `"onSite": true` for the whole Water, without a Stretch: it leaves the Status as it is.
  - **A Stretch in the document** is one of the `stretches` of its Water, in the order downstream, or at a lake in that of the club's numbers, as at 505, or of its texts. It has a `name` in German, by which the Rules name it, and a `description`, also in German, of where it begins and ends, or that no sketch shows it, as at 720. Where they apply, it has `banks`, and `"approximateEnd": true` where the sources leave an end of it open. The Banks are `left` and `right` as seen downstream, or `north`, `east`, `south` and `west` where the club names them so. Each one listed gets a Status, so list both where only one has a Rule, as at 142, and a single one only where the other is no part of the Stretch. The Stretches make up the whole Water: enter the rest of it too, also without a Rule, as at 143, or a Water with a single closed Stretch counts as closed. A part that not every source counts to the Water is a Stretch too, with a `ban` and a `note` where the newest or the stricter source leaves it out, as the upper one at 125. Where a lake allows fishing on marked parts of its shore alone, as 560, 721 and 770 do, these are one Stretch, and the rest of the shore is another, with a `ban`. The signs that mark them are an On-site Rule of kind `other`, since a `ban` on site would say that a sign can close them. A Water that is one Stretch needs none in the document, unless its Banks differ, as at 180, or an end of it is approximate, as at 110. Where a river runs through a lake that is another Water, as 125 does through the Mammutsee, its Stretches end at the lake, and the map draws no line in it.
  - **A Line in the document** is one of the `lines` of its part `openStreetMap`, which lies beside the Rule books, holds for every Season, and is under the ODbL (README, License). It has the number of its `water`, and `points` as `[latitude, longitude]` in the order downstream. Take them from OpenStreetMap through the Overpass API, cut them at the ends of the Water, thin them out to 2 m (Douglas-Peucker) and round them to 5 decimals. The first Line of a Water passes within 50 m of its `place`; a further one, such as a side arm, may pass within 50 m of one before it instead. A pond beside a river that is a Stretch of the same Water, as the Hunteteich is at 152, has no course to take over: draw its Line by hand, with a few points along the middle of its outline in OpenStreetMap from one end to the other, in the direction in which the river runs beside it. Such a Stretch has no `banks`, since a pond has no downstream. Where a Water has a Line, each of its Stretches has `from` and `to`, as `latitude` and `longitude`: two points on the same Line, `from` upstream, each at most 10 m off it. Place them by the club's text and sketch, and say how in `docs/research/the-clubs-waters-and-rules.md` (The ends of the Stretches). East and west, or north and south, follow from where the whole Stretch runs, from its first to its last point.
  - **The fish in the document**: `fish` of a Rule book has the `species` for all Waters, in the order in which the sheet lists them, and `fish` of a Water has those for which it has something of its own. Both have their `sources`, a list of HTTPS addresses, and a `note` in German for what the values alone don't say: where the sources disagree, such as on bait at a Water with a Size window, where the Water lies in both states, as 144 does, or where a species may not be caught at all, as the crayfish at 171. A Water with a note alone has an empty list of `species`. A species has its `name` in German, and what applies of `closedSeason`, one period with `from` and `to`, which is all year from `01-01` to `12-31`; `minimumSize` and `maximumSize` in cm, both where there is a Size window; `noMinimumSizeAsBait`, which a Water takes back with `false`; `dailyLimit`; and `keeping`, which is `required` for a species that has to be taken out, `forbidden` for one that may not be kept, and else `allowed`. What differs between the states is in `inStates`, by state. Each value replaces only the same one: a Water's own that of its state, and that of the state the one for both. A Water names a species by the very name it has in the Rule book.
  - **The Predator Rules in the document**: `predatorRules` of a Rule book is a list with the general one, a Rule like any other, but always for the whole Water, without `stretches` or `banks`. A Water without `predatorRules` follows it. A Water that has the list follows its own instead, and an empty one means that none holds there, as at the Düte and the Nette. What these two say on lures belongs into their `rules`, like any other Rule on rods and bait, once these are entered. The Predator Rules stay out of `rules`, where they would change the Status. The sheet shows the `note` of one, as at 760, which has the general one with a note.
  - **The seams**, `Seams.swift`: the clock, the network and the folder the app stores in. Tests replace these three and nothing else. A UI test does it with launch arguments, which can also bring an invented Rule book: `--now <moment>`, `--without-network`, `--answers <JSON>` (the only addresses the app then reaches, each with its answer in Base64), `--empty-storage` and `--rule-book <JSON>` (`Launch.swift`). They exist in debug builds only.
  - **The network** is `WebNetwork.swift`, the one adapter by which the app loads. It refuses every host but nwaev.de and GitHub's raw address, also after a redirect. It is in the package, and not in the app target, so that unit tests cover its limits.
  - **The storage** is `KeptFiles.swift`: a folder of files per purpose, such as `news`, which stays out of the phone's backup.
  - **Pages of the club** are read with `HTMLTokens.swift`, and pictures with `PictureReader.swift`. What the network brings is untrusted: the app runs nothing of it and shows no HTML.
- `App/`: the Xcode project. `NWA/` is the app target: SwiftUI views and what binds them to the package. `NWAUITests/` holds the XCUITests, `Screenshot.swift`, `SafarisView.swift`, `MapZoom.swift`, `Scrolling.swift`, and `InventedRuleBook.swift`, the Rule book of the journeys that run on invented Waters. Both folders are synchronized with their targets, so a new file needs no change to `project.pbxproj`, which was written by hand and lists no source file. The shared scheme `NWA` builds the app and tests the UI tests.
- `.github/workflows/`: CI, Dependabot's auto-merge, and the weekly check of the club's pages (`club-pages.yml`), which opens an issue where a page differs from its fingerprint in `.github/club-pages.tsv`. `.github/scripts/`: the scripts CI, the pipeline, the Makefile and the git hooks in `.githooks/` run, each with a `*_test.sh`, and the `*_test.sh` with no script beside them, which check the repo itself: the workflows' pinned Actions, the budget of UI tests, the version of the Rule book, what the app is built as, and the build settings and docs for building to the iPhone.
- `.claude/`: the pipeline's skills, agents and the `ship-tickets` workflow.
- `artifacts/` and `.build/`: screenshots, and the builds and result bundles. Both are ignored by git.

## Conventions

- Swift 6 language mode with strict concurrency, warnings as errors, iOS 26.0 as the minimum. `swift format` with its default style is the formatter and the linter.
- Unit tests use Swift Testing; UI tests use XCTest, which XCUITest requires. Unit tests carry the detail; UI tests are a few journeys, one per main flow, within the budget that `make check` enforces (`docs/agents/pipeline.md`, UI tests stay few).
- No third-party package without a decision in a spec.
- Whoever updates the Rule book runs `make fingerprints PAGES='...'` for the club's pages they compared it with, in the same PR, also for a changed page that changes no Rule. A page whose fingerprint is not renewed is reported again each week; one renewed without a look at it is never reported, so leave out the pages you did not compare.
- Conventional Commits, one subject line per commit. Commit messages and PR bodies end with their own content: no Co-Authored-By trailer, no "Generated with Claude Code" footer. The `commit-msg` hook in `.githooks/` strips every `Co-Authored-By` and `Claude-Session` trailer from a commit's message, and the blank lines they leave at its end. `.github/scripts/install-hooks.sh` switches it on: it sets `core.hooksPath` to `.githooks` in the repo's config, which every worktree shares.
- One branch `ticket/<issue>-<slug>` and one PR per ticket into `main`, squash-merged; the PR body says `Closes #<issue>`.
- `main` is the only long-lived branch, and a release is a tag on it, which only the User pushes (ADR 0001). It changes only through a PR with `make check` and `make e2e` green, never by a force push; `docs/setup.md` says how GitHub enforces that. For now CI skips its `make e2e` job (`if: false` in `.github/workflows/ci.yml`), whose check then counts as passed, so on CI only `make check` tests a PR. Never push to `main` directly.
- Code, comments, docs, issues, PRs and commits are in English. The app's text is in German, in the words `GLOSSARY.md` gives in brackets.
- The bundle ID is `de.tim-pankoke.NWA`, a placeholder until the first release. The project sets no development team, since the simulator needs none. To build to the iPhone, the User sets theirs in `App/Local.xcconfig`, which git ignores and `App/Project.xcconfig` includes where it exists.

## Data and secrets

- No secret, API key, signing certificate, provisioning profile or App Store Connect key in the repo.
- No personal data in fixtures, logs, issues or PRs. Tests use invented names and addresses at `example.com`.
- No news, picture or text of the club in the repo, in tests or in screenshots. Tests read invented pages in the structure of the club's (`InventedNewsPage.swift`, `InventedArticlePage.swift`) and draw their pictures by code.
- Screenshots come only from a simulator, never from a device.

## Pipeline

Requirements reach code through `/feature` (grill → spec → tickets) and `/ship-spec` (tickets → reviewed, simulator-verified PRs into `main`, each merged once the merge gate `.github/scripts/merge-ticket-pr.sh` passes it). Agents merge ticket PRs through that gate only; the User merges every other PR and makes every release. Stages and gates: `docs/agents/pipeline.md`.

## Agent skills

### Issue tracker

GitHub Issues on `tim-pankoke/nwa-app-ios`. A spec is a file in `docs/specs/` plus a tracking issue; its tickets are sub-issues. See `docs/agents/issue-tracker.md`.

### Triage labels

The default triage labels plus `spec`, `in-progress` and `needs-human`. See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: `GLOSSARY.md` is the project's language, and `docs/adr/` holds the decisions. See `docs/agents/domain.md`.
