# Grilling session: the waters on a map, and the news (2026-12-27)

## Starting brief

> An app for the fishing club NWA (nwaev.de). Its main purpose: members see the waters and rivers that their permit includes, and what is allowed on each, such as the times when certain fish may not be caught or certain baits may not be used. The website lists all of it. The main view is a map with all waters; a river is shown as a mark on the river. A tap opens the details. A second page shows the latest news from the website. That is the first version. Some waters have complicated cases: on some rivers, only one bank may be fished for part of the year.

## Facts gathered before round 1

In `docs/research/the-clubs-waters-and-rules.md`. The ones that shape the questions:

- 60 numbered waters: 30 still waters, 23 river stretches, 7 canal stretches.
- What holds on a day comes from the general rules, the state, the water's own rules and the board's orders. The closed seasons per species are not on the water pages.
- Some rules cannot be computed from a date, since only a sign on site states them.
- The rules change for 2027. The Hunte's page already shows the new ones, the permit PDF still the old ones.
- OpenStreetMap has every river as a line. Where a stretch begins and ends has to be placed by hand.
- The news has no feed. The old app's news service returns nothing.
- The club's texts and pictures are under copyright, and this repo is public.

## Round 1

Every recommendation was accepted, but for Q1, where the User added the depth maps.

| # | Question | Recommendation | Answer |
| --- | --- | --- | --- |
| Q1 | The club's part, and its content | The User's own project for now, and unofficial, which the app says, with the permit as what counts. The rules in our own words, a link to the club's page per water, and none of its texts, sketches or photos. The User asks the club before anyone else gets the app. | as recommended, **but the app takes the depth maps from the website** |
| Q2 | Does the app work out what holds now? | Yes, per stretch and bank, with weekdays and sunset, and all rules of the year below. Where a sign decides, it says so, and never shows a plain "open". | as recommended |
| Q3 | Which rules a water shows | Its own, combined with the general ones that apply there: closed seasons, sizes, daily limits, the ban on lures and dead bait. No rules of conduct, unless the water has its own. | as recommended |
| Q4 | Rivers on the map | A pin when zoomed out, the stretch as a line when zoomed in, coloured by status, with one line per bank where the banks differ. Lakes have a pin alone. The lines come from OpenStreetMap; the User checks where each begins and ends. | as recommended |
| Q5 | How a changed rule reaches the app | The rules are a data file in this repo: part of the app, and downloaded in its latest version from GitHub. It works offline, and each water shows when its rules were last checked. | as recommended |
| Q6 | The season | 2027 alone, built on the website as it is today, and brought up to date once the new permit is out, before anyone relies on the app. | as recommended |
| Q7 | The canals | On the map in a neutral colour, with a note and a link to the AVN. No status and no rules. | as recommended |
| Q8 | The news | The news items alone, those of the local groups too, newest first, read from the website without a server. | as recommended |
| Q9 | The language | German, in the club's own words. Code and docs in English. | as recommended |

## Facts gathered before round 2

- 24 of the 30 still waters have a depth map: JPEGs of about 800 px in width, 2.6 MB in all, which load without a login. They have no coordinates, so they cannot lie on the map.
- They were made with the software Dr. Depth. The website shows them as a background under an empty picture, which keeps a visitor from saving them with a right click.

## Round 2

Every recommendation was accepted.

| # | Question | Recommendation, accepted |
| --- | --- | --- |
| Q10 | How the depth maps get into the app | Loaded from the club's website when a lake is opened, credited to the club, and kept on the phone for use offline. None in this public repo, which would republish them. The User asks the club about them together with the app. |
| Q11 | What the colours mean | They speak of this water, now. Red: no fishing, at night too where night fishing is banned. Yellow: a seasonal limit applies, or only some stretches or banks are open. Green: nothing seasonal applies; rules that hold all year are listed, and change no colour. A sign symbol on top where a sign on site decides too. The general ban on lures and dead bait from 1 February to 15 May is a notice on the map and at each water it affects, since it would turn nearly every water yellow. |
| Q12 | Another day | A button "Heute" on the map picks any day of the season, for the map and the details. The colour of another day is that of its daytime, with a ban at night noted. |
| Q13 | A water's page | A sheet from the bottom: name, number, today's status with its reason and its next change; the water's rules through the year, by stretch and bank; the fish, those in closed season first, then sizes and daily limits; the depth map; directions in Apple Maps, the club's page, and the date of the last check. |
| Q14 | Finding a water | The map opens on all waters. A search by name or number, a satellite view, and the User's own location where they allow it, which never leaves the phone. No favourites, no filters. |
| Q15 | A news article | Title, picture and text in the app's own layout, with a button to the original. An article the app cannot read opens as the web page. What was loaded stays available offline. |
| Q16 | Sources that disagree | The newest published one wins, and the stricter one where that is unclear, which the app then says. The permit of 2027 beats the website once it is out. A water's own rule beats a general one: lures stay allowed on the Düte in spring. |
| Q17 | Noticing a change of the rules | A weekly check on GitHub compares the club's pages with their last known version, and opens an issue that names what changed. It changes no rule. The User approves each change of the data. |
| Q18 | Rules out of date | No colours: grey pins, and a message that the year has no rules yet, with a link to the club. |
| Q19 | The basics | iPhone, upright, iOS 26 or later, light and dark, no account, no tracking. The name stays "NWA" while the User alone uses the app; the final one comes before anyone else gets it. |

## Round 3

What rounds 1 and 2 left open. 36 of the 60 waters have rules of their own on their page; the 7 canals and 17 others have none.

| # | Question | Recommendation | Answer |
| --- | --- | --- | --- |
| Q20 | Who vouches for the rules? Agents enter them, and the pipeline merges ticket PRs without the User. | A water counts as unchecked until the User has compared it with the club's page. The app then says "noch nicht geprüft" on its page and has no date of a last check. The User's check is a PR of its own, which the User merges. | as recommended |
| Q21 | Do the times for boats, bait boats and driving change the colour? | No. The colour speaks of fishing from the bank: whether, where, and with which rods and bait. The other times are listed with their dates. | as recommended |
| Q22 | What if the end of a stretch is only on a sign or a rough sketch? | The line is drawn as near as the sources allow, and the water's page says that the end is approximate and the signs count. | as recommended |

## Shared understanding

The User confirmed it on 2026-12-27.

- **What it is.** An unofficial iPhone app, in German, for members of the NWA. A notice at the first launch, and a page "Info", say that it is unofficial and that the permit counts. The page also credits OpenStreetMap and the club.
- **Two tabs.** "Karte", on which the app opens, and "News".
- **The map.** All 60 waters as pins in the colour of their status, rivers also as lines when zoomed in, one per bank where the banks differ. Search, satellite view, own location, and another day. Canals are neutral and link to the AVN.
- **A water.** Status with its reason and next change, the rules of the year by stretch and bank, the fish with closed seasons, sizes and limits for this very water, the depth map, directions, and the club's page. Whether guest cards cover the water is left out, as the app is for members.
- **The rules.** One rule book per season, in our own words and with sources, for 2027 first. It is part of the app and downloaded from this repo in its latest version. Without valid rules the app shows none, and grey pins.
- **Keeping it right.** The User checks each water. A weekly check on GitHub reports what changed on the club's pages.
- **The news.** The club's news items, read from its website, in a layout for the phone, and kept for use offline.
- **Not in this version.** Favourites, filters, notifications, catch lists, the ticker, board orders as a list, events, rules for the canals, iPad, English, and the release on the App Store.

## Settled while writing the spec

- **Stretches closed all year.** Many rivers have a short one, such as at a weir. By the rule that what holds all year changes no colour, such a stretch is drawn red and listed, but does not make its water yellow.
- **A check that goes stale.** The User's check of a water carries a fingerprint of its rules, so that a later change makes the water unchecked again by itself.
- **The test data is invented**, the pages and the depth map included, since screenshots of the tests are published in the PRs.
