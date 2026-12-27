# Spec 0001: the waters on a map, and the news

## Problem Statement

A member of the angling club NWA may fish in 60 Waters, and has to know what is allowed on each. That is hard to find out at the water:

- **The rules are spread out.** The page of a Water has its own rules as free text. The closed seasons, sizes, daily limits and the yearly ban on lures are in the PDFs of the Permit, some only as scanned pictures. Lower Saxony, North Rhine-Westphalia and the Alfsee differ.
- **They depend on the date, the hour and the bank.** On the Hunte, the two banks open at different times, and the west bank in three parts. The Hase has days of the week, other Waters forbid the night.
- **There is no map of all Waters**, and the website is made for a wide screen.
- **They change.** The club decided on extensive changes for 2027, and its own sources contradict each other today.

## Solution

An unofficial iPhone app in German, named "NWA" for now, with two tabs:

- **Karte**: all Waters on a map, in the colour of their Status right now or on a day the User picks. A river shows as a line when zoomed in, with one line per Bank where the Banks differ. A tap opens the Water: whether fishing is allowed, why, until when, all its Rules of the year, its fish, its Depth map, and the way there.
- **News**: the club's News items, in a layout made for the phone.

The Rules are written into a Rule book by hand, in the app's own words. The app holds it for use without a network, and downloads its latest version from this repo.

The decisions are in `docs/grilling/2026-12-27-waters-map-and-news.md`. What the club publishes, and in what form, is in `docs/research/the-clubs-waters-and-rules.md`. The terms are those of `GLOSSARY.md`.

## User Stories

### The map

1. As the User, I want the app to open on a map that shows all 60 Waters, so that I see at once where I may fish.
2. As the User, I want each Water's pin in the colour of its Status, so that I see where fishing is allowed now without opening each one.
3. As the User, I want each Status to have its own symbol beside its colour, so that I can tell them apart if I don't see colours well.
4. As the User, I want a small sign on the pin of a Water with an On-site Rule, so that I know that a sign at the water decides too.
5. As the User, I want a river drawn as a line along its course when I zoom in, so that I see from where to where I may fish.
6. As the User, I want each Stretch of a river in the colour of its own Status, a Stretch that is closed all year included, so that I don't stand in the wrong place.
7. As the User, I want one line per Bank, side by side, where the Banks have different Rules, so that I see which side is allowed.
8. As the User, I want the Canal Waters in a neutral colour of their own, so that I don't mistake them for Waters whose rules the app knows.
9. As the User, I want to switch between the map and a satellite view, so that I find paths and banks.
10. As the User, I want to see my own location once I ask for it, so that I know which Water or Stretch I am at.
11. As the User, I want the app to work without my location, so that I can refuse it.
12. As the User, I want to search a Water by its name or number and jump to it, so that I find it faster than on the map.

### Another day

13. As the User, I want to pick any day of the Season, so that I can plan a trip.
14. As the User, I want the map and an open Water to follow the picked day, so that I can compare Waters for it.
15. As the User, I want to see clearly that another day than today is picked, and to return to today with one tap, so that I never mistake it for now.
16. As the User, I want the Status of another day to be the one of its daytime, with a ban at night named, so that the answer fits a plan for a day.

### A Water

17. As the User, I want to tap a pin, a line or a search result and see the Water's name, number and Status, so that I get the answer first.
18. As the User, I want the reason for the Status in one sentence, so that I understand it.
19. As the User, I want to know when the Status changes next, such as at sunset or on 1 July, so that I know how long the answer holds.
20. As the User, I want the Status of each Stretch and each Bank of the Water, so that I know where at the Water I may fish.
21. As the User, I want all Rules of the Water with their dates, those that hold on the day first, so that I see the whole year.
22. As the User, I want a Water that forbids the night to be closed from sunset to sunrise, with both times named, so that I stop in time.
23. As the User, I want a ban on one weekday to count on that day alone, so that the app is right on a Tuesday in November too.
24. As the User, I want On-site Rules marked as such, so that I check the signs.
25. As the User, I want the app to say where the end of a Stretch is approximate, so that I trust the signs more than the line.
26. As the User, I want the seasons for boats, belly boats and bait boats and the rules for driving and parking listed with the Water, without an effect on its colour, so that the colour speaks of fishing from the bank alone.
27. As the User, I want directions to the Water in Apple Maps, so that I get there.
28. As the User, I want to open the club's own page of the Water, so that I can read the original.
29. As the User at a Canal Water, I want to read that the AVN's rules hold there, with a link to them, so that I know where to look.

### Fish and bait

30. As the User, I want the species in Closed season on the day at the top, with the end of that season, so that I know what I must put back.
31. As the User, I want the Closed seasons that hold at this very Water, so that I need not know which state it lies in, or that the Alfsee has its own.
32. As the User, I want the minimum size per species, and the maximum size at a Water with a Size window, so that I know what I may keep.
33. As the User, I want the daily limits per species, so that I stop in time.
34. As the User, I want a notice on the map and at each Water it affects while lures and dead bait are banned, so that I bring the right bait.
35. As the User, I want that notice to be absent, or to name other dates, where a Water's own Rule says otherwise, so that I know that lures are allowed on the Düte in spring.

### Depth maps

36. As the User, I want to see the Depth map of a lake and zoom into it, so that I choose my place.
37. As the User, I want a Depth map I opened once to be there without a network, so that I have it at the water.

### Trust

38. As the User, I want to see when the Rules of a Water were last checked, or that nobody has checked them yet, so that I know how far to trust them.
39. As the User, I want to read where the club's sources disagree and which one the app follows, so that I am not surprised.
40. As the User, I want a notice at the first launch that the app is unofficial and that the Permit counts, so that I don't rely on the app alone.
41. As the User, I want a page "Info" with that notice, the sources, the version of the Rule book and what the app does with my data, so that I can look it up.
42. As the User, I want grey pins and a plain message where the app has no Rules for the day's year, so that it never gives an answer from an old Season.
43. As the User, I want all of the map's pins, the Rules and the fish to work without a network, so that the app helps where there is no reception.
44. As the User, I want corrected Rules without an update of the app, so that a change reaches me at once.

### The news

45. As the User, I want the club's News items, newest first, with picture, title and date, so that I see what is new.
46. As the User, I want to read a News item in the app in a layout for the phone, so that I need not zoom.
47. As the User, I want to open the original of a News item, and to land there where the app cannot read it, so that I never miss its content.
48. As the User, I want to pull down to refresh, so that I get the latest.
49. As the User, I want the News items I loaded before to show without a network, with the time they are from, so that the tab is never empty for no reason.

### The User as keeper of the Rules

50. As the User, I want to be told by an issue on GitHub which of the club's pages changed, so that I need not read 60 pages every week.
51. As the User, I want one sheet with each Water's Rules as the app states them, beside the link to the club's page, so that I can check them.
52. As the User, I want a Water to count as unchecked again once its Rules change after my check, so that no old check vouches for new Rules.

## Implementation Decisions

### Where the code lives

- The package holds everything that decides: the Rule book and its validation, the Status, the fish of a Water, sunrise and sunset, the search, the lines per Bank, the reading of the club's pages, the storage, and one model per tab, which the views bind to. Each text that depends on a Rule or a date is made there too.
- The app target holds the views, MapKit, the User's location, and the adapter that loads from the network.
- No third-party package.

### Status

- It is a pure function of the Rule book and a point in time. All dates and hours are in the time zone Europe/Berlin, whatever the phone's is.
- A period runs from the first minute of its first day to the last minute of its last one: "bis 15.03." includes 15 March. A period may run over the turn of the year.
- For a Stretch or Bank: **closed** when a ban holds, at night too; else **limited** when a Rule of the Water that holds for a part of the year limits rods or bait; else **open**.
- For a Water: the Status its Stretches and Banks share, or limited where they differ. A Stretch closed all year does not count, unless it is the whole Water: it is drawn as closed and listed, and changes no colour of the Water.
- These change no Status: Rules that hold all year, General Rules, On-site Rules, and Rules on boats, driving, parking or gear beside rods and bait.
- The next change is the first later moment of the Season at which the Status differs, with its cause: a date, a weekday, sunset or sunrise. Where none is left, the app says so.
- For another day than today, the Status is that at 12:00, and a ban on the night before or after it is named beside it.
- Sunrise and sunset are calculated on the phone for the place of the Water and the day, to within two minutes of the published times.
- For a day whose year has no Rule book, the Status is unknown. Canal Waters have none at all.

### The Rule book

- One document in this repo holds the Rule books of one or more Seasons, 2027 first. Its parts: the Waters with their state, place, links, Stretches and Rules; the species with sizes, limits and Closed seasons per state, and what a Water has of its own; the General Rules; and the lines.
- A Rule has its text in German, its kind (ban, rods and bait, boats, access, other), the periods, weekdays or night in which it holds, the Stretches and Banks it holds for, whether it is an On-site Rule, and its source. The app never works a date out of the text.
- The texts are our own, short, and hold every condition of the original. No sentence of the club is copied.
- Where sources disagree, the newest published one is followed, and the stricter one where that is unclear. The Rule then carries a note that the app shows. The Permit of 2027 replaces both once it is out.
- A Water's own Rule replaces the General Rule on the same subject: the Düte and the Nette have their own dates for lures, the Alfsee its own ban for predators, Closed seasons and sizes.
- The lines come from OpenStreetMap, thinned out to keep the document small, and run downstream, so that left and right follow from them. They are a part of the document of their own, under the ODbL. The README says so, and "Info" credits "© OpenStreetMap contributors".
- A Stretch is placed by hand from the club's text and sketch. An end that the sources leave open is marked as approximate.
- `make check` validates the document: 60 Waters with the club's numbers, each period a real one, each Stretch on a line, each Rule with a source, and a size below 1 MB.

### The Rule book's way into the app

- ADR 0003: it is part of the app, and the app downloads the version on `main` from GitHub's raw address, over HTTPS.
- The app asks each time it comes to the front, at most every six hours, and never waits for the answer: it shows what it holds, and changes to the new Rules once they are there.
- A downloaded document counts only if it is valid and not older than the one the app holds. Otherwise the app keeps its own, without a message.
- The document names its format. An incompatible format gets an address of its own, and the old one stays for apps not yet updated.

### The User's check

- The check of a Water is its date and a fingerprint of its Rules. Where the fingerprint no longer fits the Rules, the Water counts as unchecked, so that no change needs to remember to take a check back.
- An unchecked Water shows its Status and Rules, with "Noch nicht geprüft" in the place of the date.
- A script writes the sheet for the check, as Markdown: per Water its Rules, its Status through the year, and the link to the club's page. Another command enters a check. Only a PR that the User merges adds one. `docs/setup.md` says how.

### The weekly check of the club's pages

- A scheduled workflow loads the list of Waters, their pages, the list of the Permit's PDFs and the board's orders, one after another, and compares a fingerprint of each one's text with the last one kept in this repo.
- Where something differs, or a page is missing, it opens one issue, or updates the one still open, that names the pages with their links. It copies no text and changes no Rule. Whoever updates the Rule book updates the fingerprints in the same PR.
- A failure to reach the site is a failed run, and no change.
- GitHub switches scheduled workflows off in a public repo after 60 days without activity. `docs/setup.md` says how to switch it on again.

### The network

- The app contacts two hosts, GitHub's raw address and nwaev.de, over HTTPS, without cookies, account or tracking, besides Apple's own maps. The adapter refuses every other host.
- What comes back is untrusted: the app reads text and pictures out of it, runs nothing, and shows no HTML.
- A web page, such as the club's or the AVN's, opens in Safari's view within the app.

### Depth maps

- The app loads a Depth map from nwaev.de when the User opens the lake for the first time, keeps it, and names the club as its source. None is in this repo.
- Without a network and without a kept one, it says so and offers to try again.

### The news

- The package reads the club's list of News items and the page of an article: title, date, excerpt, picture, text with its paragraphs, and links. Anything it does not know, it skips.
- It loads the list when the tab opens, at most every 15 minutes, and on a pull. List, articles and pictures are kept, for the items on the current list alone.
- An article without a text the app can read opens as the web page.
- A list that cannot be read leaves the kept one on the screen, with its time.

### The screens

- Two tabs, "Karte" and "News". The app has a light and a dark look, follows Dynamic Type, and names each Status to VoiceOver.
- On the map: the search, the day, the kind of map, the User's location, and "Info". The app asks for the location when the User first taps its button, only while in use, and neither stores nor sends it.
- Lines show from the zoom on at which a river fills a good part of the screen. The two lines of the Banks stay apart at every such zoom.
- A Water opens as a sheet over the map, first at half height, in this order: Status; Rules by Stretch and Bank; fish; Depth map; directions, the club's page, the date of the check.
- iPhone, upright, iOS 26.0 or later.

## Testing Decisions

- **What a good test is.** It tests what the User would notice, through the package's public interface: a Water, a moment, and the Status with its reason. It knows nothing of how the Status is worked out.
- **The seams.** Three things are replaced in tests, and nothing else: the network, the clock, and the folder the app stores in. The models of the two tabs are tested on top of these.
- **Unit tests in the package carry the detail**: each kind of Rule on each side of its first and last day, the turn of the year, both changes of the clocks, night, weekdays, Banks, mixed Stretches, the next change, the validation, downloads that are broken or older, the search, and the club's pages in every form seen.
- **Fixtures are invented.** A small Rule book with invented Waters, one per kind of case, and pages in the structure of the club's with invented news. No page, picture or text of the club enters the repo, in tests or in screenshots.
- **The real Rule book has tests of its own**, one per hard case, that state its Rules as dates: the Hunte's Banks, the Nette's left Bank, the Hase on Tuesdays, the Düte's three periods, the Alfsee's sections and its own seasons, the Kronensee's bay, and the Zander in both states. They change with the Rules.
- **UI tests are five journeys**, on a fixed moment and without a network, within the budget of 12:
  1. a river with two Banks: search, map with its lines, its page, another day, back to today;
  2. a lake: its page, its fish, the notice on lures, its Depth map, generated by code;
  3. the news: list, article, back;
  4. the first launch: the notice, then "Info";
  5. the Rule book that ships with the app: the map with all Waters, and one of them opened.
- **Prior art**: the scaffold's one UI test and `Screenshot.swift`. The first journey replaces that test.
- **On the iPhone**, the User checks what no test shows: the lines against the real rivers, the location, directions, the news and Depth maps from the real site, and the app without reception.

## Out of Scope

- Rules for the canals, which the AVN makes.
- Favourites, filters, notifications, catch lists.
- The club's ticker, the list of its Board orders, its events, and guest cards.
- An iPad layout, other languages, Android.
- The release: signing, TestFlight, the App Store, the final name and an icon. They get a session of their own.
- Any part of the club's site behind its login.

## Further Notes

- **Before anyone but the User gets the app**, three things have to be done, none of them a ticket of this spec: the Rules of the Permit 2027 are in, the User has checked the Waters, and the club has been asked about the app and its Depth maps.
- The Rule book starts from the website of 27 December 2026, which already has the Hunte's Rules for 2027 but not the others.
- The map itself comes from Apple and may be blank without a network. Pins, search and pages of the Waters still work.
