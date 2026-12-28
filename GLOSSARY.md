# NWA

An unofficial iOS app for members of the angling club NWA, which shows the club's Waters on a map, with what is allowed on each, and the club's news. This is the language of its code, tests and issues. The screens are in German: where a term has a word there, it stands in brackets.

## Language

### Waters

**Water** (Gewässer):
One entry of the club's list, with its number and name: a lake or pond, a part of a river, or a part of a canal. A river that the club splits into several numbers is several Waters.
_Avoid_: Lake or river for the entry itself, spot, location

**Kind** (Stillgewässer, Fließgewässer, Kanalstrecke):
Which of the club's three lists a **Water** is on: still waters, rivers or **Canal Waters**. The list decides, not the look of the Water: the Alfsee's feeder is a river.
_Avoid_: Type, category

**Place** (Ort):
The one point on the map that stands for a **Water**: its pin is there, and directions lead there. It lies on the Water, for a river or canal somewhere along it, but not at a **Stretch** that is **Closed** all year where the Water has another.
_Avoid_: Location, which is where the User is; position

**Stretch** (Strecke):
A part of a Water with **Rules** of its own, between two points of a river, or a marked part of a lake's shore. Where a Water has one, the rest of it is a Stretch too, or several, so that they make up the whole Water. A river that runs through a lake with a number of its own has a Stretch above the lake and one below it, also without such Rules. A part of a river that the **Permit** doesn't cover is in no Stretch, and where it covers one **Bank** alone, the Stretch has only that one. Any other Water without such parts is one Stretch, which the **Rule book** holds only where its **Banks** differ or an end of it is approximate. An end of a Stretch that the sources leave open is approximate, and the signs at the Water count there.
_Avoid_: Track, section, segment

**Line** (Linie):
The course of a river as the **Document** holds it: points taken from OpenStreetMap, in the order downstream, so that left and right follow from them. A **Water** may have several, such as one more for a side arm, or for a pond beside the river, which has no left or right. A pond, and a side arm without a course there, has one drawn by hand through its outline. Each of its **Stretches** lies on one of them, between two points. The map draws it zoomed in, one line for each **Part**, in the colour of the Part's **Status**.
_Avoid_: Track, path, route, which is the way that directions lead to a Water

**Bank** (Ufer):
One side of a river. A **Rule** may hold for one Bank of a **Stretch** alone. It is named left or right as seen downstream, or by its compass direction where the club does so.
_Avoid_: Side, shore

**Part** (Teil):
What has a **Status** of its own at a **Water**, whose Status follows from those of its Parts: a **Stretch** or, where it is split into its **Banks**, one Bank of it. A Water without Stretches is a single Part.
_Avoid_: **Place**, which is the Water's point on the map

**Search** (Suche):
Finds the **Waters** whose name has a text in it, or whose number begins with it, also with the name after the number, such as "505 Alf". A name with an umlaut is found by each of the usual spellings: the Düte by "Düte", "Dute" and "Duete". An umlaut in the text finds only an umlaut, or the same letter written out.
_Avoid_: Filter, which would hide Waters on the map

**Kind of map** (Karte, Satellitenbild):
What the pins and the **Lines** lie on: the map, or the satellite view, which shows paths and banks. The User switches it, and the app keeps it.
_Avoid_: **Kind** alone, which is a Water's; map type, layer

**Location** (Standort):
Where the User is. The map shows it once the User has tapped its button and allowed it. Only the system's map knows it: the app's own code neither reads, stores nor sends it.
_Avoid_: **Place**, which is a Water's; position

**Canal Water** (Kanalstrecke):
A **Water** on a canal, for which the regional association AVN issues the permit and makes the rules, not the club. The app shows no **Rules** for it.

**Depth map** (Tiefenkarte):
The club's picture of how deep a lake is.
_Avoid_: Sketch, which is the club's drawing of where fishing is allowed

### Rules

**Permit** (Erlaubnisschein):
The club's yearly document that entitles a member to fish in its **Waters**, and that counts wherever the app differs from it.
_Avoid_: License, ticket, card

**Rule** (Regel):
One statement of what is allowed, forbidden or needed at a **Water**, a **Stretch** or a **Bank**, in the app's own words, with the times at which it holds and the source it comes from.
_Avoid_: Restriction, regulation

**Rule kind**:
What a **Rule** is about: a ban (Verbot), which forbids fishing; rods and bait, which limits them or forbids some, such as a bait; boats; access, which is driving, parking and walking to the **Water**, and the key that some need; or other. Only a ban, and a Rule on rods and bait, can change a **Status**.
_Avoid_: Kind alone, which is a Water's; type, category

**General Rule**:
A **Rule** of the **Permit** that holds at every **Water**, except where a Water's own Rule or the state it lies in says otherwise. The app has those on the **Species**, and the **Predator Rule**.

**Predator Rule** (Raubfischschonzeit):
The **General Rule** on predators such as pike and zander: for a part of the year, nobody may fish for them, nor use lures or dead fish as bait. A **Water**'s own Rule on the subject replaces it, with other dates or with none. Neither changes a **Status**. While one holds, the **notice on lures** says so.
_Avoid_: **Closed season**, which is that of a single **Species**; ban, which is a Rule that forbids fishing as such

**Notice on lures**:
What the app says while a **Predator Rule** holds, with its last day: on the map for the general one, and in the sheet of each **Water** at which one holds. There it also says where the sources disagree about it.

**Species** (Art):
A fish or a crayfish as the **Permit** names it, such as Hecht, or a group of them for which it sets one value, such as Weißfische. It has a **Closed season**, a minimum size and a **daily limit**, or some of these. A few have to be taken out whenever they are caught, and at some **Waters** one may not be kept at all.

**Bycatch** (Beifang):
A **Species** that the User has caught without setting out to. At some **Waters** nobody may set out to catch crayfish that are not native, and whoever has a Signalkrebs or a Kamberkrebs as Bycatch has to take it out all the same.

**On-site Rule** (Regel vor Ort):
A **Rule** that depends on what a sign or a person at the **Water** says, such as a closure on hunting days, so that no date decides whether it holds.

**Spawning ground** (Laichschongebiet, in a **Board order** also Laichschonbezirk):
A part of a **Water** that is kept for fish to spawn, and at which the **Permit** forbids to fish. One that the club names today lies in a **Stretch** that is **Closed** all year. Where only an older source names one, and it is not settled whether there still is one, an **On-site Rule** refers to the signs.
_Avoid_: **Closed season**, which is that of a **Species**

**Closed season** (Schonzeit):
The part of the year in which a **Species** may not be caught, or all of it. It can differ by the state a **Water** lies in, and a Water can have one of its own.
_Avoid_: Ban, which is a **Rule** that forbids fishing as such

**Size window** (Entnahmefenster):
The minimum and maximum size between which a fish may be kept, at the **Waters** that have one. Elsewhere there is only a minimum size.

**Daily limit** (Höchstens pro Tag):
How many fish of a **Species** one member may keep on one day.
_Avoid_: Quota, bag limit

**Board order** (Weisung):
A binding notice of the club's board, which may change a **Rule** between two **Permits**.

**Status**:
What the app works out from the **Rules** for a **Water**, a **Stretch** or a **Bank** at a point in time: closed (red), limited (yellow), open (green), or unknown (grey). On a **Picked day** it is that at 12:00. A **Canal Water** has none.
_Avoid_: State, which is Lower Saxony or North Rhine-Westphalia

**Closed** (gesperrt):
The **Status** where no fishing is allowed at that time, a ban at night included. A **Water** is closed only where all its **Stretches** and **Banks** are. A **Stretch** or a **Bank** closed all year does not count towards its Water, unless nothing else is left of it.

**Limited** (eingeschränkt):
The **Status** where fishing is allowed, but a **Rule** of the **Water** itself that holds for a part of the year limits rods or bait at that time, or its **Stretches** and **Banks** differ, such as where only some of them are open.

**Open** (frei):
The **Status** where no ban holds, and no **Rule** of the **Water** on rods or bait that holds for a part of the year. Rules on rods and bait that hold all year, those on boats, access or anything else, **General Rules**, a Water's own **Predator Rule** and **On-site Rules** do not change it.

**Unknown** (unbekannt):
The **Status** where the app has no valid **Rules**: nobody has entered those of the **Water** yet, or the day's year has no **Rule book**. A Water that is entered as having no Rules of its own is **Open**.

**Next change**:
The first later moment of the **Season** at which the **Status** is another one, with its cause: a date, a weekday, sunrise or sunset. A **Water** has one, and so has each **Stretch** and **Bank**: where one of these changes, the Status of the Water may stay the same.

**Night** (Nacht):
The time from sunset to the next sunrise at the **Place** of a **Water**, to the minute, as the app works it out. A **Rule** may hold at night only. Where its period, its weekday or the **Season** ends, it ends at midnight, in the middle of the night.
_Avoid_: Evening, darkness

**Picked day** (Gewählter Tag):
A day of a **Season** other than today that the User has picked on the map. The map and an open **Water** then show that day in place of today, with the **Status** at 12:00 and the bans in the **Nights** before and after it, until the User returns to today, the day itself comes, or the app starts anew. Today is never one.
_Avoid_: Selected or chosen day, date

**Season** (Saison):
The calendar year that a **Permit**, and with it the app's **Rules**, holds for.

**Rule book** (Regelwerk):
All **Waters**, **Stretches** and **Rules** of one **Season**, the **General Rules** among them, as the app holds them. The **Lines** are not in it, since they are the same in each Season.
_Avoid_: Database, dataset

**Document**:
The file that holds the **Rule books** of one or more **Seasons**, and the **Lines**. It is part of the app, and names its format and its version. The app uses the newest one it has: the one it ships with, or a **Download**.
_Avoid_: Database, dataset, data file

**Download**:
The latest **Document** of this repo, as the app loads it when it comes to the front, and keeps it. It counts only where it is valid and not older than the Document the app holds. New **Rules** reach the app by it.
_Avoid_: Update, which is a new version of the app itself

**Check** (Prüfung):
The User's comparison of a **Water**'s **Rules** with the club's sources, with its date. It covers all that the Water has of its own: its Rules, **Stretches** and **Banks**, its **Predator Rules** and its fish. It counts only while their **Fingerprint** is the same as on that day, so it lapses once they change, and the Water is unchecked again (noch nicht geprüft).
_Avoid_: Verification, review

**Sheet for the Check**:
What the app states about each **Water**, as a list for the User to compare with the club's sources: its **Status** through the year and all that a **Check** covers, with the links to them.
_Avoid_: Sheet alone, which is what the app shows of a Water

### The club's website

**Club page**:
A page of the club's website on which the **Rules** rest: one of its three lists of **Waters**, the page of a Water, the list of the **Permit**'s PDFs, or the list of the **Board orders**. Its own text is what it says itself, without the ticker, the menus, the news and the events around it.
_Avoid_: Source, which is where a single **Rule** comes from

**Fingerprint**:
A short code worked out from a text, which shows that the text has changed without holding any of it. The repo keeps one of each **Club page**'s own text, and each **Check** has that of the **Rules** it is for.
_Avoid_: Hash, checksum

**Weekly check**:
The comparison of every **Club page** with its last known **Fingerprint**, once a week on GitHub. It names the pages that are changed, new or missing in an issue, and changes no **Rule**.
_Avoid_: **Check** alone, which is the User's

### News

**News item** (Nachricht):
One entry of the club's news on its website, by the club or one of its local groups. Its short notices ("Ticker") and **Board orders** are not News items.
_Avoid_: NWA-Nachrichten, which is the club's printed magazine (Vereinszeitschrift)

**News page**:
The page of the club's website that lists its latest **News items**, newest first, with the title, the day, the **Excerpt** and mostly a picture of each. The app reads its list from there.
_Avoid_: **Club page**, which is one that the **Rules** rest on

**Article**:
What a **News item** says in full, with its text and pictures. It has a page of its own on the club's website, the original (Original), which the app reads and shows in a layout for the phone.
_Avoid_: Post, story

**Excerpt**:
The first words of a **News item**'s **Article**, as the **News page** has them.
_Avoid_: Summary, teaser

### The app itself

**Notice on the app** (Hinweis zur App):
What the app says of itself: that it is no app of the club, that it can be wrong or out of date, and that the **Permit** and the signs at the **Water** count. It stands before everything else at the first launch, until the User confirms it, and at the top of **Info**.
_Avoid_: Notice alone, which may be the **notice on lures**; disclaimer

**Info**:
The page on the app itself, which a button on the map opens: the **Notice on the app**, the **Season** and version of the **Rule book** in use, the version of the app, the sources, and what the app does with the User's data. The version of the Rule book is that of the **Document** it is in.
_Avoid_: About, imprint, settings
