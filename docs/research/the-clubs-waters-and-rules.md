# The club's waters, rules and news

Read on 2026-12-27 from nwaev.de: the three lists of waters, all 60 water pages, the PDFs of the permit under "Normen", the board's orders ("Weisungen"), the news, and two of the map sketches. It says what is there and how it is shaped, in our own words; the club's text is the source.

## The waters

- 60 waters, each with a number: 30 still waters, 23 river stretches, 7 canal stretches. The old Expo app (`tim-pankoke/nwa-app`, `data/waters.json`, last changed in August 2023) lists the same 60 numbers.
- The site has a page for a 61st water that none of the three lists has: 785, "Hafenbecken Osnabrück", under the still waters (`section=gew_einz&nr=785&gewaess=still`), with where it lies, its permitted stretches, and restrictions of its own: closed parts, a limit of 15 anglers in the harbour area, and parking. Only the menu beside the pages of the other still waters links to it. An order of the board of 14 June 2026 is about it too, and the old app does not have it. The app follows the lists and leaves it out, as spec 0001 counts 60 Waters without it, until the User decides whether it belongs to the Rule book. The weekly check of the club's pages watches it all the same.
- A river is split into several numbered waters: the Hase is 142, 143, 144, 145 and 148, the Hunte 151 and 152, the Düte 115 (Lower Saxony) and 118 (North Rhine-Westphalia).
- A water page has: number and name, where it lies, whether guest cards cover it, the club group that looks after it, an address for navigation, a link to Google Maps (on all but the canals), the restrictions as free text, and mostly a map sketch, a depth map or a portrait as a picture or PDF.
- About a third of the pages list no restriction. The general rules hold there all the same.
- The 7 canal pages are empty. The permit for the canals comes from the Anglerverband Niedersachsen (AVN), with its own rules at av-nds.de.
- Water 736 (the small Dalumer Teich) is listed, and closed all year.

## How the pages answer

- Each page has its own part between the comments `<!--Anfang LinkeSpalte-->` and `<!--Ende LinkeSpalte-->`, and a part beside it between the same marks for `RechteSpalte`: a menu of the waters beside a water, and the list of all orders beside the newest one. The ticker, the news and the events are on the home page.
- The lists of the still waters and the rivers are maps. The names of the waters are only in the titles of the map's links.
- The site answers with status 200 for pages it doesn't have: with an empty page, without number and name in its heading, for an unknown water, and with the home page for an unknown section.
- All 66 pages, one after another with a second between them, load in about 85 seconds.

## Where a rule comes from

What holds at a water on a day is put together from up to four places:

1. **The general rules** of the permit (PDFs of December 2025): fishing for predators is closed from 1 February to 15 May, and with it lures and dead fish as bait; closed seasons and minimum sizes per species; a daily catch limit per species; rods, groundbait, boats.
2. **The state**: the closed season of the Zander ends on 15 May in Lower Saxony and on 31 May in North Rhine-Westphalia, where it starts on 1 April and not on 15 March.
3. **The water's own rules**, which replace or add to the general ones: the Alfsee (505) has its own closed seasons and minimum sizes; seven waters with an "Entnahmefenster" (Hunte 151 and 152, both Heideseen, Kronensee, Linner See, Niedringhaussee) also set a maximum size for Barsch, Hecht and Zander.
4. **The board's orders and the news**, between two permits.

The tables of closed seasons, sizes and catch limits are scanned pictures in the PDFs, without text.

The PDF of the still waters also marks some waters with symbols, which a text export of it leaves out. A key stands for one that the club's office hands out, says the PDF "Gewässerordnung". The three Dalumer Teiche (734, 735, 736) have it, and their pages do not mention it.

## The fish

Read again on 2026-12-27: the scanned tables of the four PDFs "Schonzeiten", "Mindestmaße", "Entnahmefenster" and "Fangbeschränkung", the PDFs of the waters, all 53 pages of still waters and rivers, and the 11 orders of the board. The values are in the Rule book's document. What is easy to miss:

- **The maximum sizes** hold at the waters whose name has the symbol of a window in the PDFs, which a text export leaves out: 151, 152, 720, 721, 740, 748 and 755. Their pages say so in words. A fish has to be larger than the one size and smaller than the other.
- **Bait fish**: Barsch, Plötze, Güster and Rotfeder have no minimum size when taken as bait, says a footnote. The table of the maximum sizes, which has the Barsch too, has no such exception and doesn't mention bait. Which of the two holds there is unclear, so the app follows the stricter reading: it names no exception for the Barsch at the seven waters, and a note says so.
- **Lordsee (540)**: no carp may be kept. The PDF adds that each Wels has to be taken out and killed, without a season or a size, which the page does not mention.
- **Mehner Teich (775)**: 1 carp and 1 tench a day.
- **Hunte (151, 152)**: the PDFs of December 2025 allow 10 fish a day in all until 30 June. The club's news of 14 December 2026 on the Hunte drops the limit for 2027.
- **Crayfish**: an order of the board of 26 November 2025 says that each Signalkrebs and Kamberkrebs caught has to be taken out. The Permit only gives them no minimum size. The same order forbids to catch crayfish that are not native at 171, 172, 734, 735 and 736, while the Permit and the page of 172 allow a crayfish net there from 16 May to 14 October. The app lists both crayfish as to be taken out, and has a note on the ban at the five waters.
- **Lures and dead bait**: beside the Alfsee, the Düte and the Nette, the page of 760 says that lures are allowed there, without a date and next to a rule on groundbait. The entry in the PDF of the still waters says the same. Neither mentions the general rule on predators, so the app does not take this for an exception: its notice shows there in spring, with a note on what the sources allow. For the Alfsee's feeder (504), the "Gewässerordnung" announces a special rule that neither its entry nor its page has.
- **144** begins in North Rhine-Westphalia, and the app shows the values of Lower Saxony for all of it. The Permit does not say which hold there, so a note names what differs in North Rhine-Westphalia: the season of the Zander, and the Quappe, which is protected there all year.

## The kinds of rule on the water pages

| Kind | Example |
| --- | --- |
| Closed for part of the year | Düte and Nette (172): 15 October to 15 March |
| Other bait and rods for part of the year | Düte: 16 March to 15 May one rod, artificial lures only |
| A weekday | Hase 145 and 148: no fishing on Tuesdays in November and December |
| Night, from sunset to sunrise | Riesenfoot (506), Lordsee (540), Schlichthorster Teich (732), the larger two Dalumer Teiche (734, 735): never at night; Alfsee: depends on section and month; Hunte 152: a part of the west bank in May and June |
| One bank of the river | Hunte 152: the east bank from 1 July to 31 October, the west bank in three sections with three periods; Nette 171: the left bank between two points closed from 15 October to 1 June; Hase 142: the bank on the side of the manor, which its sketch names as the left one, closed from October to December; Nonnenbach 180: the right bank alone, which only the PDF says |
| A closed section | Hunte: around the weir "An der Oelmühle"; Hase 143: along the railway; Recker Aa 112: several, which only its sketch and the signs show, with fishing from the north bank alone at one place |
| Numbered sections | Alfsee: sections 1 to 6 |
| A part of a lake for part of the year | Kronensee: the bathing bay from 15 May to 15 September; Linner See: boats in its right-hand part |
| Gear, bait, tents, boats, parking | many still waters |
| Only a sign on site says so | hunting days at the Stockumer See, folding signs at the Kronensee, "note the signs" |

The last kind cannot be computed from a date. The exact ends of closed sections are often only in a sketch or on a sign.

## The rules change now

- News of 14 December 2026: the board decided extensive changes for 2027, to be explained by the end of the year, the Hunte first.
- The page of the Hunte 152 already shows the new rules. The permit PDF of December 2025 still has the old ones, such as closed until 15 May and no treble hooks until 30 June. So the club's own sources contradict each other today.
- They also differ in detail: the text of 151 closes the river up to the weir, the sketch up to 150 m below it. So does the PDF of December 2025. The page of 152 closes the weir without a length.
- By that [news](https://www.nwaev.de/index.php?section=artikel&id=401), what is reordered at the Hunte is the river from the Hunteteich to the Dümmer. The special daily limit and the ban on multiple hooks at the Hunte are dropped, and partly covered by general rules now. More signs at the ends of the stretches are to be put up at the start of 2027, since the distances are hard to follow on site.
- The new order of 152 names no closure between the weir and the Hunteteich, a part that the news does not name as reordered. The PDF of December 2025 closes the whole of 152 from 1 January to 15 May, that part too. So it is open whether the old closure still holds there. The app follows the stricter source and closes it, until the User or the Permit of 2027 settles it.
- The page of 152 allows driving on the accesses C1 and C2 only from 1 July to 31 October. The [board's order of 13 May 2023](https://www.nwaev.de/index.php?section=weisu&id=78) allows fishing, and walking or driving on the accesses, in the Boringhauser Wiesen from 1 July only. The app follows the stricter order for the accesses.
- The order does not say where these meadows are. By the [regulation of the nature reserve](https://www.nwaev.de/00/script_datei.php?verz=norm&datei=nds/2022-08-22-westl-duemmerniederung.pdf) it rests on, which spells them Borringhauser Wiesen, they reach to the Gänsemarsch, and the Rüschendorfer Wiesen are where fishing is allowed on the west bank from 1 July to 31 December. So the app has them at the stretch between the two, from the Gänsemarsch to 120 m above the Randkanal, beside which the sketch of 152 shows C1 and C2 too. That stretch is closed until 30 June, as the order wants it, and the west bank from the Hunteteich to the Gänsemarsch, open from 1 May, is outside them.

## The geography

- OpenStreetMap has every river, brook and canal of the list as a line, checked by name through the Overpass API. Its data may be used under the ODbL, with the credit "© OpenStreetMap contributors".
- It has no left and right bank of these rivers as lines of their own. A line beside the river can be drawn from the river's line and its direction.
- Where a stretch begins and ends is in the club's text and sketches, by bridges, streets and distances. It has to be placed by hand, once per stretch.
- How the stretches were placed is below.
- The old app has a point for each water, and lines only for 6 canal stretches.
- Compared with OpenStreetMap on 2026-12-27, all but 4 of these points lie on their water. 149 lies in the Hase beside the pond, 180 below the end of its 650 m, 303 and 304 beside the canal. That of 125 lies on it, but in the part that the app closes all year, so the app has the bridge of the K 149 below the Mammutsee instead. The club's page of 560 links to the point of 506.
- Two waters cross the state border: 144 begins in North Rhine-Westphalia and ends in Lower Saxony, where its point is, and 301, whose point is in North Rhine-Westphalia, continues into Lower Saxony.

### The ends of the stretches

In the column "From", text is the page of the water, PDF its entry in the [PDF of the rivers](https://www.nwaev.de/00/script_datei.php?verz=norm&datei=nwa/2512fliessgewaesser.pdf) of December 2025, and sketch the one that its page links to.

#### The Hunte

Placed by hand on the river's line from OpenStreetMap (Overpass API, 2026-12-27: the ways `waterway=river` with the name Hunte), by the text and the sketch of each water's page. The distances are measured along that line.

| Water | End | Place | From |
| --- | --- | --- | --- |
| 151 | Bridge of the Osnabrücker Straße, Bohmte | 52.35780, 8.30188 | text |
| 151 | 220 m above the Hauptstraße, Hunteburg | 52.43657, 8.28301 | text, measured from its bridge |
| 151, 152 | Bridge "An der Oelmühle", Hunteburg | 52.43946, 8.28296 | text |
| 152 | 150 m below "An der Oelmühle" | 52.44079, 8.28322 | sketch of 151 and PDF |
| 152 | Beside the Hunteteich, 210 m above the mouth of the Bornbach | 52.46194, 8.29497 | sketch, where the lines of the banks begin; the text only names the pond, and the PDF of December 2025 begins at the mouth |
| 152 | 540 m below the Rüschendorfer Straße, which is the bridge at the Schäferhof | 52.47693, 8.30574 | text; the sketch has it about 65 m earlier |
| 152 | 120 m above the Randkanal | 52.49055, 8.30631 | text and sketch |
| 152 | The mouth in the Dümmer, 350 m below the Randkanal | 52.49350, 8.31102 | sketch; OpenStreetMap's river goes on for about 550 m |

The Hunteteich is the pond west of the river, OpenStreetMap's way 129448986. Its line is drawn by hand through that outline, from its western to its north-eastern corner. The page gives the ends at the Rüschendorfer Straße and the Randkanal as "about", so they are approximate in the Rule book, as are the one beside the Hunteteich and the mouth, which only the sketch shows.

#### The 11 streams

Placed in the same way on 2026-12-27. The places are where OpenStreetMap's course crosses the bridge, street or boundary. Their rules are in the second table.

A portrait is an article from the club's magazine that the page links to. There is one of [the three Aa and the Ahe](https://www.nwaev.de/06gewaesser/102/102_profil.pdf) (101 to 104, issue 3/2009; the page of 101 links to the sketch in its place), of the [Bühner Bach](https://www.nwaev.de/06gewaesser/110/110_profil.pdf), the [Recker Aa](https://www.nwaev.de/06gewaesser/112/112_profil.pdf) (4/2013), the [Flöte](https://www.nwaev.de/06gewaesser/125/125_profil.pdf), the [Großer Dieckfluss with the Twiehauser Bach](https://www.nwaev.de/06gewaesser/130/130_profil.pdf) and the [Nonnenbach](https://www.nwaev.de/06gewaesser/180/180_profil.pdf). Those without an issue do not name theirs, and their files are of 2007 and 2008. The Elze has none.

| Water | End | Place | From |
| --- | --- | --- | --- |
| 101 Deeper Aa | Start: the boundary between Andervenne and Fürstenau, at Settrup | 52.51299, 7.61262 | text, PDF, sketch and portrait |
| 101, 102 Große Aa | The bridge of the Schapener Straße (K 316) in Freren, 100 m below the mouth of the Schaler Aa | 52.47206, 7.55807 | text, PDF, sketch and portrait |
| 102 | End: the bridge at the streets Langer Wall and Kuhlort | 52.46007, 7.54491 | text, PDF, sketch and portrait |
| 103 Schaler Aa | Start: the boundary between Hopsten-Schale and Freren | 52.46436, 7.59159 | text, PDF and sketch |
| 103 | End: the mouth in the Deeper Aa | 52.47258, 7.55927 | text, PDF and sketch |
| 104 Ahe | Start: the boundary between Fürstenau-Settrup and Freren | 52.47583, 7.61042 | text and sketch; the PDF names none |
| 104 | End: the mouth in the Deeper Aa at Gut Hange | 52.47911, 7.56661 | text and sketch; the PDF names Gut Hange alone |
| 110 Bühner Bach | Start, approximate: the boundary of Ueffeln | 52.43526, 7.86596 | portrait |
| 110 | End: the mouth in the Hase | 52.39491, 7.96043 | text, PDF and portrait |
| 112 Recker Aa | Start, approximate: the boundary between Mettingen and Recke, in the Wöstewiesen, 360 m above the Kowallstraße | 52.35584, 7.76033 | sketch; text and PDF name the Wöstewiesen alone |
| 112 | End: the boundary between Recke and Hopsten, south of the Hammermühle | 52.36221, 7.65180 | text, PDF and sketch |
| 120 Elze | Start: the bridge of the Dammer Straße (L 80) in Hunteburg | 52.44036, 8.27175 | text, PDF and sketch |
| 120 | End: the mouth in the Hunte | 52.45584, 8.28838 | text, PDF and sketch |
| 125 Flöte | Start: the boundary between the districts of Osnabrück and Vechta | 52.44555, 8.10218 | text and sketch |
| 125 | Start by the PDF, down to which the app closes it, approximate: the boundary between Vörden and Hörsten | 52.48068, 8.07124 | PDF and portrait |
| 125 | The mouth in the Mammutsee | 52.48617, 8.06607 | sketch, which leaves out the lake |
| 125 | Where it leaves the Mammutsee | 52.48729, 8.06560 | sketch |
| 125 | End: the mouth in the Vördener Aue | 52.49943, 8.05646 | text, PDF, sketch and portrait |
| 130 Großer Dieckfluss | Start: the boundary between Preußisch Oldendorf and Stemwede, at the street Am Schierfeld by the L 557 | 52.35341, 8.49904 | text, PDF and sketch |
| 130 | End, approximate: 430 m above the Varler Straße (L 769) | 52.43511, 8.52107 | text; the sketch has another, and the PDF names the boundary with Rahden alone |
| 131 Twiehauser Bach | Start: the corner of the Lübbecker, the Gestringer and the Erfmeyer Straße, near the Rethlage | 52.35754, 8.52234 | PDF and sketch; the text names none |
| 131 | End: the mouth in the Großer Dieckfluss | 52.43111, 8.51023 | text, PDF and sketch |
| 180 Nonnenbach | Start: 10 m below the bridge of the Wittenfelder Allee (K 147) | 52.44470, 8.03325 | text and PDF |
| 180 | End, approximate: 650 m farther down | 52.45033, 8.03584 | text and PDF; the sketch has another |

Their rules, as version 7 of the Rule book has them. "None of its own" means that neither the page nor the PDF names one; the general rules of the permit hold there all the same. All were compared with the pages and the PDF on 2026-12-27.

| Water | Rules | From |
| --- | --- | --- |
| 101 Deeper Aa | None of its own | text and PDF |
| 102 Große Aa | None of its own | text and PDF |
| 103 Schaler Aa | None of its own | text and PDF |
| 104 Ahe | None of its own | text and PDF |
| 110 Bühner Bach | None of its own | text and PDF |
| 112 Recker Aa | Closed from 15 February to 15 March | text and PDF |
| 112 | On site: parts of it are closed, and just below the Hammermühle only the north bank is allowed | sketch; text and PDF refer to the signs and closed parts alone |
| 112 | Access: drive to the car park Alkemeier over the Maiwiese only | text and PDF |
| 112 | Access: keep off the fields along the river; walking on the bank itself is allowed | sketch |
| 120 Elze | None of its own | text and PDF |
| 125 Flöte | Closed all year from the boundary of the districts down to the one between Vörden and Hörsten; none on the rest | PDF, which begins there; the text names no rule, and has the water begin at the boundary of the districts |
| 130 Großer Dieckfluss | On site: signs on both banks mark the end, and beyond them fishing is not allowed | text and PDF |
| 131 Twiehauser Bach | None of its own | text and PDF |
| 180 Nonnenbach | The left bank is closed all year, so that the right one alone is allowed | PDF; the text names no bank |

What the sources leave open, or say differently:

- **110**: the page only names the places it passes, and the PDF refers to the club's printed map for the start. The portrait has it on the edge of Ueffeln, about 5 km above the road from Neuenkirchen to Bramsche. The boundary of Ueffeln is 5.4 km above it. The club's [overview map of all rivers](https://www.nwaev.de/06gewaesser/karte_fliess.jpg) starts the line some 2 km farther down, but is off by more than 1 km at other waters too.
- **112**: the text names the Wöstewiesen east of the Kowallstraße, and only the sketch shows that the water begins at the boundary. The sketch also shows three protected parts and a biotope in which fishing is forbidden, and a short part just below the Hammermühle where only the north bank is allowed. The page refers to signs for the closed parts, so the app has all of this as one rule on site, and its line does not tell them apart.
- **125, the start**: the page and its sketch have it at the boundary of the districts, 5.7 km above the Mammutsee. The PDF names the municipal boundary between Vörden and Hörsten. Both are parts of Neuenkirchen-Vörden today, and by OpenStreetMap and the [state's cadastre](https://opendata.lgln.niedersachsen.de/doorman/noauth/verwaltungsgrenzen_wfs?SERVICE=WFS&REQUEST=GetCapabilities) (LGLN 2026, CC BY 4.0) their boundary crosses the Flöte at one point alone (52.48068, 8.07124), 5 km farther down and 750 m above the lake.
  - The PDF is the newest statement on the start. The page's sentence is the same today as in the Web Archive's copies of [15 April 2024](https://web.archive.org/web/20240415042023/https://nwaev.de/index.php?section=gew_einz&Param=&nr=125&gewaess=fliess), [12 October 2024](https://web.archive.org/web/20241012002617/https://www.nwaev.de/index.php?section=gew_einz&Param=&nr=125&gewaess=fliess) and [17 June 2026](https://web.archive.org/web/20260617071753/https://www.nwaev.de/index.php?section=gew_einz&Param=&nr=125&gewaess=fliess), and the server dates the sketch 28 February 2023. Since June 2026 only the page's link to the map has changed, as it has at 120 and 180. It leads to the bridge of the Osnabrücker Straße, 1.1 km above the PDF's boundary, so into the part that the app closes.
  - The app follows the PDF, which is the stricter source too. The part from the boundary of the districts to the one between Vörden and Hörsten is a stretch closed all year, with a note, until the User or the Permit of 2027 settles it.
  - Where the PDF means the boundary to be is not certain. The portrait names the same one, but puts it 4 to 5 km above the lake, and describes the Schützenstraße and the Osnabrücker Straße as below the start, which are 2.3 and 1.9 km above the lake. The app has the point of the cadastre, the strictest reading, and marks it as approximate.
- **125, the lake**: the Flöte runs through the Mammutsee, which is the water 550. The sketch leaves the lake out, and so does the app: one stretch ends where the Flöte enters it, and the next begins where it leaves it.
- **130**: the text has the end about 430 m before the Varler Straße, at the boundary with Rahden. In OpenStreetMap that boundary reaches the right bank 440 m above the street and crosses the river 260 m above it, which is where the sketch ends. An older portrait goes on to the street. The app follows the text, and signs on both banks mark the end.
- **180**: the PDF allows the right bank alone, which the page does not say. The portrait has the anglers on the eastern bank, which is the right one. The page and the PDF give 650 m, while the sketch and the portrait show about 800 m; the app follows the texts, which are the stricter ones. OpenStreetMap calls it Nonnebach.

#### The Hase, the Düte, the Nette and the Alfsee's feeder

Placed in the same way on 2026-12-27, on the ways with a `waterway` and the names Hase, Tiefe Hase, Zuleiter (Hase), Düte, Nette, Kleine Nette and Lechtinger Bach. Their rules are in the second table.

| Water | End | Place | From |
| --- | --- | --- | --- |
| 142 | Approximate: Gut Stockum, the bridge at the manor | 52.25782, 8.16410 | text; the bridge by the sketch |
| 142 | Natberger Brücke (Lüstringer Straße) | 52.25883, 8.15105 | text |
| 142, 143 | Railway bridge in Fledder, below its last track | 52.26793, 8.09124 | text and sketch |
| 143 | Schellenbergbrücke | 52.26877, 8.08429 | text |
| 143 | Approximate: about 100 m below the footbridge at the weir beside the Ringlokschuppen | 52.27143, 8.06166 | sketch, where the closure ends; the text names the weir, which is at 52.27186, 8.06282 |
| 143, 144 | Bridge between Halen and Hollage (Hollager Straße) | 52.33782, 7.94773 | text |
| 144 | Where the Hase goes under the Mittellandkanal | 52.39083, 7.95150 | text |
| 145 | Distribution structure at Sögeln, the bridge over the weir of the Tiefe Hase | 52.43606, 7.99475 | text and sketch |
| 145 | Municipal boundary of Rieste and Sögeln, north-west of Malgarten | 52.45975, 8.02424 | text; the sketch has it 5 m away |
| 148 | Meschers Brücke (Quadenorter Weg) | 52.57188, 7.96409 | text and sketch |
| 148 | Nabers Brücke (Zum Ahrbruch) | 52.64953, 8.00222 | text and sketch |
| 148 | Approximate: upper side arm, the northern end of its outline | 52.61012, 7.99065 | OpenStreetMap; see below |
| 148 | Approximate: mouth of the upper side arm, 400 m below the K 138 | 52.60910, 7.99182 | OpenStreetMap and the aerial image; see below |
| 148 | Approximate: lower side arm, the south-eastern end of its outline | 52.61394, 7.99589 | OpenStreetMap; see below |
| 148 | Approximate: mouth of the lower side arm, 1.2 km below the K 138 | 52.61531, 7.99784 | OpenStreetMap and the aerial image; see below |
| 504 | Distribution structure at Sögeln, the bridge over the weir of the feeder | 52.43611, 7.99420 | text and sketch |
| 504 | Dreihorstbrücke | 52.46322, 7.96820 | text and sketch |
| 115 | Approximate: steelworks in Georgsmarienhütte | 52.21063, 8.04301 | text; the point by the sketch |
| 115 | Approximate: Malberger Straße (K 302) | 52.21169, 8.03906 | sketch |
| 115 | Approximate: riding stable in Holzhausen, upper end | 52.22244, 8.02430 | sketch |
| 115 | Approximate: the same, lower end | 52.22445, 8.02136 | sketch |
| 115 | Approximate: bridge of the street Im Dütetal | 52.22938, 8.01759 | sketch |
| 115 | Approximate: Hermann-Ehlers-Straße (K 301) | 52.23041, 8.01700 | sketch |
| 115 | Approximate: where the river parts above Gut Sutthausen | 52.23215, 8.01545 | sketch |
| 115 | Approximate: Von-Korff-Allee, eastern arm | 52.23487, 8.01440 | sketch |
| 115 | Approximate: Von-Korff-Allee, western arm | 52.23395, 8.01173 | sketch, which closes both arms |
| 115 | Approximate: mouth of the western arm in the eastern one, below the Von-Korff-Allee | 52.23763, 8.01185 | OpenStreetMap, where the two courses meet; no text names it |
| 115 | Approximate: Dütekolksiedlung, upper end | 52.24227, 8.00731 | sketch |
| 115 | Approximate: bridge of the street Zum Dütekolk | 52.24501, 8.00676 | sketch |
| 115 | Approximate: 180 m above the Lengericher Landstraße | 52.25112, 7.98675 | text of the sketch, which draws less |
| 115 | Approximate: Lengericher Landstraße | 52.25267, 7.98685 | sketch |
| 115 | Approximate: 200 m above the Tecklenburger Fußweg | 52.25749, 7.97788 | sketch |
| 115 | Approximate: Tecklenburger Fußweg | 52.25872, 7.97607 | sketch |
| 115 | Approximate: 440 m above the mouth of the Wilkenbach | 52.25999, 7.97177 | sketch as drawn; its text closes only the part from about 250 to 150 m above the mouth |
| 115 | Approximate: 160 m above that mouth | 52.26071, 7.96957 | sketch |
| 115 | Approximate: 200 m above the Hüninger Weg | 52.27744, 7.96019 | sketch |
| 115 | Approximate: 370 m below it, where the hunting ground begins | 52.28135, 7.95713 | sketch |
| 115 | Approximate: end of the hunting ground | 52.28866, 7.94935 | sketch, which draws it in two pieces with 140 m between them |
| 115 | Approximate: 50 m above the ramp in Atter | 52.28948, 7.94801 | see below |
| 115 | Approximate: 50 m below it | 52.29109, 7.94788 | see below |
| 115 | Approximate: bridge of the Birkenallee (K 9) in Atter | 52.29192, 7.94607 | sketches of 115 and 118, which have the end of 115 here; see below |
| 115, 118 | Border of the two states | 52.30124, 7.93238 | text and PDF |
| 118 | Approximate: 30 m above the wooden bridge at Tüchters Mühle | 52.31009, 7.94108 | text, "about" |
| 118 | Wooden bridge at Tüchters Mühle (Alter Mühlenweg) | 52.31015, 7.94151 | text |
| 118 | Approximate: 30 m above the bridge at the Mühle Bohle (Zur Kupfermühle) | 52.31894, 7.95204 | text, which ends it at a pasture fence; measured here from the bridge |
| 118 | Approximate: 30 m below the mill | 52.31971, 7.95206 | text, which doesn't say from where at the mill; measured here from its lower wall in OpenStreetMap |
| 118 | Mouth in the Hase | 52.33226, 7.95457 | text |
| 171 | Bridge Unländer Damm, Rulle | 52.34396, 8.05829 | text |
| 171 | Approximate: inn Zum alten Kloster, 44 m without the left bank, upper end | 52.33715, 8.05255 | text; the place by the sketch |
| 171 | Approximate: the same, lower end | 52.33693, 8.05212 | the same |
| 171 | Approximate: Lechtinger Bach, edge of the state forest | 52.33556, 8.05063 | text; the edge of the wood on its left bank, by the aerial image |
| 171 | Mouth of the Lechtinger Bach | 52.33251, 8.05549 | text |
| 171 | Approximate: between Sandbreite and Erlengrund, without the left bank, upper end | 52.33049, 8.05793 | sketch |
| 171 | Approximate: the same, lower end | 52.32966, 8.05909 | sketch |
| 171 | Approximate: Am Haupthügel, 25 m without the left bank, upper end | 52.32665, 8.06248 | text; the place by the sketch |
| 171 | Approximate: the same, lower end | 52.32650, 8.06276 | the same |
| 171 | Mouth of the Niederrielager Bach | 52.32581, 8.07929 | text |
| 171 | 50 m above Knollmeyers Mühle | 52.32444, 8.08158 | PDF; the page has no distance there |
| 171 | 50 m below Knollmeyers Mühle | 52.32372, 8.08245 | text |
| 171 | Approximate: city boundary of Osnabrück, end of the left bank | 52.31893, 8.08558 | text; the sketch has the end 40 m further down |
| 171 | Approximate: trout ponds, end of the right bank | 52.31556, 8.07742 | sketch |
| 171 | Approximate: Östringer Esch, left bank from | 52.31505, 8.07400 | sketch |
| 171 | Approximate: Östringer Esch, right bank from | 52.31517, 8.07229 | sketch |
| 171 | Approximate: Östringer Esch, left bank until | 52.31486, 8.07135 | sketch |
| 171 | Approximate: Östringer Esch, right bank until | 52.31335, 8.07022 | sketch |
| 171 | Approximate: Kloster Nette, left bank from | 52.31184, 8.06842 | sketch |
| 171 | Approximate: first bridge of the Östringer Weg | 52.31176, 8.06807 | sketch |
| 171 | Approximate: second bridge of the Östringer Weg, right bank until | 52.31174, 8.06613 | sketch |
| 171 | Approximate: below the convent, right bank from | 52.31158, 8.06525 | sketch |
| 171 | Approximate: end of the grounds of the convent, left bank from | 52.31054, 8.06471 | sketch |
| 171 | Approximate: inlet of the bypass above Böhnes Mühlenteich | 52.30846, 8.05616 | text; the point by the sketch |
| 171 | Approximate: bypass, where OpenStreetMap has its beginning | 52.30849, 8.05476 | OpenStreetMap; the sketch has it at the inlet, 160 m further up |
| 171 | Approximate: bypass, mouth below the Nackte Mühle | 52.30746, 8.05261 | OpenStreetMap |
| 172 | 50 m above the Haneschstraße | 52.30728, 8.05259 | text |
| 172 | Approximate: convent St. Angela, upper end of its grounds | 52.30078, 8.04418 | sketch |
| 172 | Approximate: the same, lower end | 52.29967, 8.04202 | sketch |
| 172 | Mouth in the Hase | 52.29379, 8.02418 | text |

Where an end is only in a sketch, the sketch was fitted to OpenStreetMap's course of the river and the end read off. Measured for four of the sketches, such a fit is off by 4 to 8 m on the water on average.

An end is marked as approximate where only a sketch, OpenStreetMap or an aerial image shows it, where the text gives it as "about" so many metres or doesn't say from where, and where the sources differ on it. A stretch with such an end is approximate in the Rule book, also where the end is at a bridge or where the river parts: no text confirms it, so the signs count there. The descriptions in the Rule book give some of these ends by their distance from a bridge or a weir, measured along the river's line.

Their rules, as version 8 of the Rule book has them, with "none of its own" as at the streams. "General rules" are the [PDF of the permit's general rules](https://www.nwaev.de/00/script_datei.php?verz=norm&datei=nwa/2512gewaesserordnung.pdf) of December 2025. All were compared with the pages and the PDFs on 2026-12-27.

| Water | Rules | From |
| --- | --- | --- |
| 142 Hase | The left bank, on the side of the manor, is closed from 1 October to 31 December between Gut Stockum and the Natberger Brücke | text and PDF |
| 143 Hase | Closed all year from the Schellenbergbrücke to about 100 m below the weir at the Ringlokschuppen | text and PDF, which end it at the weir; the 100 m below it by the sketch |
| 144 Hase Halener Feld | None of its own | text and PDF |
| 145 Tiefe Hase | Closed on each Tuesday in November and December | text and PDF |
| 145 | The Schwarzmundgrundel is allowed as dead bait | general rules |
| 148 Hase | Closed on each Tuesday in November and December | text and PDF |
| 148 | The two side arms on the west bank are closed all year, and the fenced ground there is not to be entered | text and PDF, which name one arm without its place; see below |
| 148 | The Schwarzmundgrundel is allowed as dead bait | general rules |
| 504 Alfsee's feeder | The Schwarzmundgrundel is allowed as dead bait | general rules |
| 504 | Access: drive on the service road on the west bank, south of the Dreihorstbrücke, only with the club's badge, and note the sign at the gate | text and PDF, which name the side in different words; see below |
| 504 | Below the Dreihorstbrücke the feeder belongs to the Alfsee (505), where the regulation of the nature reserve holds | text |
| 115 Düte (NDS) | Closed from 15 October to 15 March | text and PDF |
| 115 | From 16 March to 15 May one rod, for spinning or fly fishing and with lures alone, without imitations of maggots or worms | text for the lures and the imitations, PDF for the two ways to fish |
| 115 | From 16 May to 14 October two rods with any bait, or in their place one spinning rod, one lift net or one crayfish net | text and PDF |
| 115 | Barbless hooks, or hooks with the barb pressed down, all year | text and PDF |
| 115 | Closed all year on both banks: from the steelworks to the Malberger Straße, from the street Im Dütetal to the Hermann-Ehlers-Straße, both arms at Gut Sutthausen down to the Von-Korff-Allee, along the Dütekolksiedlung, and the last 180 m above the Lengericher Landstraße | sketch, to which text and PDF refer |
| 115 | Closed all year on the left bank: at the riding stable in Holzhausen | sketch |
| 115 | Closed all year on the right bank: the last 200 m above the Tecklenburger Fußweg, from 440 to 160 m above the mouth of the Wilkenbach, and from 200 m above to 370 m below the Hüninger Weg | sketch, whose text closes less at the Wilkenbach |
| 115 | Closed all year: the ramp in Atter and 50 m on either side of it, where the bank and the water are not to be entered | text and PDF, which don't say which ramp; see below |
| 115 | On site: the right bank of the hunting ground below the Hüninger Weg is closed while there is hunting, as signs then say | sketch |
| 115 | Access: no stopping in the street Im Stavern in Holzhausen, also where it is a private way | text and PDF |
| 118 Düte (NRW) | Closed from 15 October to 15 March | text and PDF |
| 118 | From 16 March to 15 May one rod with lures, as at 115 | text and PDF, as at 115 |
| 118 | From 16 May to 14 October two rods, or one of the other things, as at 115 | text and PDF |
| 118 | Barbless hooks, or hooks with the barb pressed down, all year | text and PDF |
| 118 | Closed all year on both banks: the last 30 m or so above the wooden bridge at Tüchters Mühle, and from 30 m above the bridge at the Mühle Bohle to 30 m below the mill | text and PDF |
| 118 | Access: no driving or parking on the ways to the Mühle Bohle and on its grounds | text and PDF |
| 118 | Access: the private part of the Alter Mühlenweg at Tüchters Mühle, which signs mark, is not to be driven on | text and PDF |
| 171 Nette (Ruller Flut) | Closed from 15 October to 15 March | text and PDF |
| 171 | The left bank is closed from 15 October to 1 June between the mouth of the Niederrielager Bach and Knollmeyers Mühle | text and PDF |
| 171 | One rod all year, for spinning or fly fishing and with lures alone, without imitations of maggots or worms | text for the lures and the imitations, PDF for the two ways to fish |
| 171 | Barbless hooks, or hooks with the barb pressed down, all year | text and PDF |
| 171 | All bypasses are closed all year; the app draws the one at the Nackte Mühle alone | text and PDF, which name none; see below |
| 171 | The permit holds at the drawn banks alone, and not at Knollmeyers Mühle, from 50 m above to 50 m below it | text, PDF and sketch; the 50 m above the mill are in the PDF alone |
| 171 | On site: note the signs | text |
| 172 Nette | Closed from 15 October to 15 March | text and PDF |
| 172 | From 16 March to 15 May one rod with lures, as at 115 | text and PDF, as at 115 |
| 172 | From 16 May to 14 October two rods with any bait, or in their place one spinning rod or one lift net | text and PDF; both allow a crayfish net too, which the board's order rules out; see below |
| 172 | Barbless hooks, or hooks with the barb pressed down, all year | text and PDF |
| 172 | Closed all year on both banks within the enclosure of the convent St. Angela | text and PDF; its ends by the sketch |

What the sources leave open there, and what the app does:

- **The ramp of 115.** The club closes 50 m above and below "the ramp" (Sohlgleite) without saying which. The app closes the one in Atter, 250 m above the Birkenallee: the state's terrain model has the river fall by 1.3 m there, and the aerial image shows rough water on both sides of the bridge of a track. That it is the one the club means is an assumption. The model has more such steps outside the closed parts, which the app doesn't mark: 1.5 m about 550 m below the start of 115, where trees hide the river in the image, 0.9 m at the Von-Galen-Straße and in the wood 1.05 km above the Lengericher Landstraße, and 0.7 m about 480 m above the ramp in Atter. The note of the Rule says to keep the distance at every other ramp too.
- **The end of 115.** The page and the PDF of December 2025 have 115 end, and 118 begin, at the border of the states. The sketches of both change from 115 to 118 at the bridge of the Birkenallee, 1.9 km above. The app follows the page and the PDF, which agree and of which the PDF is the newest source. The part between is a stretch of its own at 115, and its description says that the sketches count it to 118, as that of the first stretch of 118 does. It has no ban, since fishing is allowed there by each source, in the same periods and with the same limits on rods. Only the fish differ, by the state: the zander has its closed season from 15 March to 15 May in Lower Saxony, where this part lies, and from 1 April to 31 May in North Rhine-Westphalia.
- **The side arm of 148.** The club closes a fenced side arm on the west bank of the Hase without its place. Between the two ends of 148, two arms open into the river on that bank, 400 m and 1.2 km below the K 138. The aerial image shows no fence, so the app closes both until somebody has seen it. Their lines are drawn by hand through OpenStreetMap's outlines, the ways 241667986 and 1357157069: the upper one from the northern end of its outline, and the lower one from the south-eastern end, each down to its mouth.
- **Two arms at Wersen (118).** Below the Eversburger Straße the Düte parts. Tüchters Mühle is on the eastern arm, which the app follows. The club doesn't name the western one, at the Mühle Kluth, so the app has no line there.
- **Side channels of 172.** The Nette parts several times between the Haneschstraße and the Nettebad. The club names none of these channels, and the app has the main one alone.
- **The Permit's parts of 171.** Where neither bank is covered, the app has no stretch: 50 m on either side of Knollmeyers Mühle, between the trout ponds and the Östringer Esch, from there to the convent, and just below its second bridge. The club closes all bypasses without naming one. OpenStreetMap has one, at the Nackte Mühle.
- **One rod with lures.** At 115, 118 and 172 from 16 March to 15 May, and at 171 all year, one rod is allowed. The page demands lures, without imitations of maggots or worms, and names no way to fish. The PDF allows spinning and fly fishing alone, and names no bait. The app has both conditions in one Rule, with a note.
- **Rods from 16 May to 14 October.** At 115, 118 and 172 two rods are allowed then, or one of several other things. That limits rods for a part of the year, so these waters are limited in that time and never open.
- **The crayfish net of 172.** The page and the Permit allow one from 16 May. The board's order of 26 November 2025 forbids to catch crayfish that are not native there, so the app leaves the net out and says so in a note.
- **The service road of 504.** From the Dreihorstbrücke to the south, the page allows it with the badge west of the railway side, and the PDF on the side of the railway. In the sketch the railway runs west of the feeder, so the app has the road on the west bank.

## The news

- `index.php?section=nachr` lists the news as plain HTML, newest first: picture, title, date, an excerpt, and a link to the article. There is no RSS feed and no API.
- An article is a picture, a title and simple text in a page of a fixed width of about 1000 px, which reads badly on a phone.
- The list holds 30 items, back to May 2025. 3 of them have no picture.
- All 30 articles use the same simple tags (div, br, b, i), without a link or a table in the text. An article is the first cell of the table with the id `anfang`, and the site's own links are in the row below. The cell has one `div` after another, by class: `txt12` the title, `txt11` in bold a subtitle, `txt9` who wrote it, `txt10` the picture with its caption, and `txt11` the text. A subtitle is on 5 pages, a name on 5, a caption on 2, and a picture on 27, one each. The three measured are 800 px wide.
- The page of an article has no date of its own. The list has one for each. The line with the name mostly ends with another, the day on which the text was written.
- For a number without an article, the site answers with status 200 and the same page, with an empty title and an empty text.
- Beside the news, the site has the "Ticker" (short notices) and the "Weisungen" (orders of the board, which are binding).
- The service behind the old app's news returns an empty list today.

## Rights

The site's legal notice puts its content under German copyright: copying is allowed for private, non-commercial use, and anything beyond that needs written consent. This repo is public. Facts, such as the dates of a closed season, are free to state in our own words; the club's texts, sketches and photos are not.

## The depth maps

24 still waters have a depth map (149, 520, 530, 540, 550, 560, 710, 711, 720, 721, 725, 727, 728, 730, 731, 740, 745, 748, 755, 760, 765, 770, 775 and 780). Its page is `index.php?section=gew_tk&…`, and the picture itself `00/script_bild.php?schub=42&bild=<name>.jpg`, a JPEG of about 800 px in width, up to 236 KB, 2.6 MB in all. It loads without a login or a cookie. The pictures hold no coordinates. The page shows them as a background under an empty picture, which keeps a visitor from saving them with a right click.

## GitHub as the source of the rules and as the watcher

- `raw.githubusercontent.com` serves a file of a public repo's `main` with `cache-control: max-age=300` and an ETag, so a merged change is there after about five minutes.
- "In a public repository, scheduled workflows are automatically disabled when no repository activity has occurred in 60 days" (GitHub Docs, Events that trigger workflows).
