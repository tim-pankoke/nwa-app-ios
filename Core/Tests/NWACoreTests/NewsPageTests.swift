import Foundation
import NWACore
import Testing

@Suite("The News page")
struct NewsPageTests {
  @Test func anItemHasItsTitleDateExcerptOriginalAndPicture() throws {
    let page = InventedNewsPage.page(
      InventedNewsPage.row(
        id: 402, title: "Neuer Steg am Mustersee", date: "24.12.2026",
        excerpt: "Der Steg ist fertig. Ab sofort...", picture: InventedNewsPage.picture("steg")))

    let item = try #require(try NewsPage.items(in: page).first)

    #expect(item.id == 402)
    #expect(item.title == "Neuer Steg am Mustersee")
    #expect(item.germanDay == "24. Dezember 2026")
    #expect(item.excerpt == "Der Steg ist fertig. Ab sofort...")
    #expect(
      item.original.absoluteString == "https://www.nwaev.de/index.php?section=artikel&id=402")
    #expect(
      item.picture?.absoluteString
        == "https://www.nwaev.de/00/script_bild.php?schub=10&verz=nwaev&bild=steg.jpg")
  }

  @Test func anItemWithoutAPictureHasNone() throws {
    #expect(try item(InventedNewsPage.row(picture: nil)).picture == nil)
  }

  /// The site's own small images, and a picture from elsewhere, are none.
  @Test(arguments: [
    "04logo/trans.gif", "https://www.example.com/00/script_bild.php?bild=steg.jpg",
    "http://www.nwaev.de/00/script_bild.php?bild=steg.jpg", "javascript:alert(1)", "",
  ])
  func anImageThatIsNoPictureOfTheNewsIsSkipped(source: String) throws {
    #expect(try item(InventedNewsPage.row(picture: source)).picture == nil)
  }

  @Test func theItemsKeepTheOrderOfThePage() throws {
    let page = InventedNewsPage.page(
      InventedNewsPage.row(id: 9), InventedNewsPage.row(id: 12), InventedNewsPage.row(id: 3))

    #expect(try NewsPage.items(in: page).map(\.id) == [9, 12, 3])
  }

  @Test(arguments: [
    ("Größe übertrifft äußerste Erwartung", "Größe übertrifft äußerste Erwartung"),
    ("Gr&ouml;&szlig;e &Uuml;BER &auml;lles", "Größe ÜBER älles"),
    ("K&ouml;der &amp; Haken &lt;neu&gt;", "Köder & Haken <neu>"),
    ("&bdquo;Petri&ldquo; &ndash; &quot;Heil&quot;", "„Petri“ – \"Heil\""),
    ("5&nbsp;&euro; &#8211; &#x2013; &#252;", "5 € – – ü"),
    ("&amp;lt;b&amp;gt;", "&lt;b&gt;"),
    // No entity, and none that there is: it stays as it is.
    ("Hecht & Zander &c; &unbekannt; &#xD800; &#x110000; &;", nil),
    ("3 < 5, <3 und A&B", nil),
  ])
  func itsTextHasItsUmlautsAndEntitiesAsCharacters(source: String, text: String?) throws {
    let item = try item(InventedNewsPage.row(title: source, excerpt: source))

    #expect(item.title == text ?? source)
    #expect(item.excerpt == text ?? source)
  }

  @Test func itsTextIsPlainAndOnOneLine() throws {
    let source = """
      Zwei  <i>schr&auml;ge</i>
      Zeilen<br/>am<!-- <b>nicht</b> --> See<script>alert("1 > 0")</script><STYLE>b{}</STYLE>
      """
    let item = try item(InventedNewsPage.row(title: source, excerpt: source))

    #expect(item.title == "Zwei schräge Zeilen am See")
    #expect(item.excerpt == "Zwei schräge Zeilen am See")
  }

  @Test(arguments: [
    ("1.2.2027", "1. Februar 2027"), ("31.12.2026", "31. Dezember 2026"),
    ("29.02.2028", "29. Februar 2028"), ("29.02.2027", nil), ("00.13.2026", nil),
  ])
  func onlyARealDayIsADate(date: String, day: String?) throws {
    let item = try item(InventedNewsPage.row(date: date, excerpt: "Der Text"))

    #expect(item.germanDay == day)
    #expect(item.excerpt == "Der Text")
  }

  @Test func anItemWithoutADateIsShownWithoutOne() throws {
    let item = try item(InventedNewsPage.row(date: nil, excerpt: "[Neu] Der Text"))

    #expect(item.title == "Neuer Steg am Mustersee")
    #expect(item.germanDay == nil)
    #expect(item.excerpt == "[Neu] Der Text")
  }

  @Test func anItemWithoutAnExcerptHasNoText() throws {
    #expect(try item(InventedNewsPage.row(excerpt: "")).excerpt == "")
  }

  @Test(arguments: [
    InventedNewsPage.row(id: nil),
    InventedNewsPage.row(title: nil),
    InventedNewsPage.row(title: " &nbsp; "),
    InventedNewsPage.row().replacing("</b>", with: ""),
    InventedNewsPage.row().replacing("section=artikel", with: "section=anderes"),
    InventedNewsPage.row().replacing("&id=7", with: "&id=sieben"),
    InventedNewsPage.row().replacing("index.php", with: "https://www.example.com/index.php"),
    #"<tr><td><a href="index.php?section=artikel"#,
  ])
  func aBrokenItemDoesNotCostTheOthers(broken: String) throws {
    let page = InventedNewsPage.page(
      InventedNewsPage.row(id: 1), broken, InventedNewsPage.row(id: 2))

    #expect(try NewsPage.items(in: page).map(\.id) == [1, 2])
  }

  @Test func anItemWhoseRowDoesNotEndIsReadUpToTheNext() throws {
    let page = InventedNewsPage.page(
      InventedNewsPage.row(id: 1).replacing("</td></tr>", with: ""), InventedNewsPage.row(id: 2))

    #expect(try NewsPage.items(in: page).map(\.id) == [1, 2])
  }

  @Test func anItemThatIsThereTwiceIsListedOnce() throws {
    let page = InventedNewsPage.page(
      InventedNewsPage.row(id: 1, title: "Oben"), InventedNewsPage.row(id: 2),
      InventedNewsPage.row(id: 1, title: "Unten"))

    #expect(try NewsPage.items(in: page).map(\.id) == [1, 2])
    #expect(try NewsPage.items(in: page).first?.title == "Oben")
  }

  /// The home page has Articles too, but several in one row and in another form.
  @Test func aPageThatIsSomethingElseIsAnError() {
    let home = InventedNewsPage.page(
      """
      <tr><td><b>Eins</b> Text <a href="index.php?section=artikel&id=1">mehr</a>\
      <b>Zwei</b> Text <a href="index.php?section=artikel&id=2">mehr</a></td></tr>
      """)
    let others = ["", "{}", "Wartungsarbeiten", "<", "<b", "<a href=", "<!--", "<script>", "&"]
      .map { Data($0.utf8) }

    for page in [InventedNewsPage.page(), home, Data([0xFF, 0xD8, 0xFF, 0x00])] + others {
      #expect(throws: NewsPage.Unreadable.self) { try NewsPage.items(in: page) }
    }
  }

  /// The one item of a page with that row.
  private func item(_ row: String) throws -> NewsItem {
    let items = try NewsPage.items(in: InventedNewsPage.page(row))
    #expect(items.count == 1)
    return try #require(items.first)
  }

  /// No page keeps the app busy for long. Each of these would, if what does not
  /// end were looked for again from every place.
  @Test(
    .timeLimit(.minutes(1)),
    arguments: ["<", "<!--", "<a ", "<a b=\"", "</", "&", "&#", "<script>", "<tr><b>x</b>[ "])
  func aLargePageWithoutEndsIsReadInOneGo(piece: String) {
    let page = InventedNewsPage.page(String(repeating: piece, count: 100_000 / piece.count))

    #expect(throws: NewsPage.Unreadable.self) { try NewsPage.items(in: page) }
  }
}
