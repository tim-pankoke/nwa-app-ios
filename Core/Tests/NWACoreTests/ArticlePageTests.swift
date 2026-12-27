import Foundation
import NWACore
import Testing

@Suite("The page of an Article")
struct ArticlePageTests {
  @Test func anArticleHasItsTitleDatePictureAndText() throws {
    let article = try article(
      InventedArticlePage.page(
        title: "Neuer Steg am Mustersee", picture: InventedNewsPage.picture("steg"),
        text: "Der Steg ist fertig.<br />\n<br />\nAb sofort ist er offen."))

    #expect(article.title == "Neuer Steg am Mustersee")
    #expect(article.germanDay == "24. Dezember 2026")
    #expect(
      article.parts == [
        .picture(InventedNewsPage.address(ofPicture: "steg")), .paragraph("Der Steg ist fertig."),
        .paragraph("Ab sofort ist er offen."),
      ])
  }

  /// Written as Markdown here, whose styles are those of the text.
  @Test(arguments: [
    ("Heute <b>Köder</b> <i>frei</i>", "Heute **Köder** *frei*"),
    ("Heute <strong>Köder</strong> <em>frei</em>", "Heute **Köder** *frei*"),
    ("<b>Beides <i>zugleich</i></b>, dann nicht", "**Beides *zugleich***, dann nicht"),
    ("<b>Zwei<br />Zeilen</b>", "**Zwei**\n**Zeilen**"),
    ("Kein</b> Fett</i>, <b>fett</b> <i>schräg</i>", "Kein Fett, **fett** *schräg*"),
  ])
  func itsTextHasItsBoldAndItalicWords(source: String, markdown: String) throws {
    #expect(try paragraphs(source) == markdown.split(separator: "\n").map { try styled($0) })
  }

  @Test(arguments: [
    "Am See heute", " Am  See\nheute ", "Am<b> </b>See<i>&nbsp;heute</i>",
    "<b>Am </b> See <b></b>heute",
    "Am S<b>ee</b> <i> </i>heute<br />",
  ])
  func itsWordsHaveOneSpaceBetweenThem(source: String) throws {
    #expect(try paragraphs(source).map { String($0.characters) } == ["Am See heute"])
  }

  @Test(arguments: [
    ("Zwei  W&ouml;rter\n am&nbsp;See ", ["Zwei Wörter am See"]),
    ("Eins<br>zwei<BR/>drei", ["Eins", "zwei", "drei"]),
    ("<br /><br />Eins<br />\n<br />\n&nbsp;<br /> zwei<br /><br />", ["Eins", "zwei"]),
    ("Eins<div>zwei</div>drei<p>vier<p>fünf", ["Eins", "zwei", "drei", "vier", "fünf"]),
    (
      "<ul><li>Eins<li>zwei</ul><h2>drei</h2>vier<hr>fünf",
      ["Eins", "zwei", "drei", "vier", "fünf"]
    ),
  ])
  func eachLineOfItsTextIsAParagraph(source: String, paragraphs: [String]) throws {
    #expect(try self.paragraphs(source) == paragraphs.map { AttributedString($0) })
  }

  @Test(arguments: [
    ("https://www.example.com/karte?a=1&amp;b=2", "https://www.example.com/karte?a=1&b=2"),
    ("http://www.example.com", "http://www.example.com"),
    (" HTTPS://www.example.com/See ", "https://www.example.com/See"),
    ("//www.example.com/see", "https://www.example.com/see"),
    ("index.php?section=termin&M=11", "https://www.nwaev.de/index.php?section=termin&M=11"),
  ])
  func itsTextHasItsLinks(source: String, address: String) throws {
    let text = #"Zur <a class="rot10" href="\#(source)">Karte <b>hier</b></a>, bitte"#

    var link = AttributedString("Karte ") + (try styled("**hier**"))
    link.link = URL(string: address)
    #expect(try paragraphs(text) == [AttributedString("Zur ") + link + AttributedString(", bitte")])
  }

  /// Safari's view opens web pages alone, and stops the app at any other address.
  @Test(arguments: [
    "mailto:info@example.com", "tel:+490000", "javascript:alert(1)", "data:text/html,x",
    "file:///etc/hosts", "nwa://see", "#anfang", "", " ", "https://", "https:///see", "http:see",
  ])
  func aLinkThatLeadsToNoWebPageIsText(source: String) throws {
    #expect(try paragraphs(#"Am <a href="\#(source)">See</a>"#) == ["Am See"])
  }

  /// What the app does not know, it skips.
  @Test(arguments: [
    "Am <blink>See</blink>", "<o:p>Am</o:p> <span class=\"rot8\">S</span>ee",
    "Am <!-- <b>nicht</b> -->See", "Am<script>alert(\"1 > 0\")</script> <STYLE>b{}</STYLE>See",
    "Am <u>S</u><font color=red>ee</font></unbekannt>",
  ])
  func tagsItDoesNotKnowAreSkipped(source: String) throws {
    #expect(try paragraphs(source) == ["Am See"])
  }

  @Test(arguments: [
    (
      """
      Termine:<table border=1>
      <tr><th>Tag</th> <th>Ort</th></tr>
      <tr><td>Samstag</td>
      <td><b>Mustersee</b></td></tr> </table>Bis dann
      """, ["Termine:", "Tag · Ort", "Samstag · Mustersee", "Bis dann"]
    ),
    // A cell without a text keeps its place, so that the next one stays in its own.
    (
      """
      <table><tr><th></th><th>Jan</th><th>Feb</th><th>März</th></tr>
      <tr><td>Hecht</td><td> </td><td><br></td><td><b>frei</b></td></tr>
      <tr><td>Aal</td><td>frei</td><td></td><td></td></tr>
      <tr><td></td><td>&nbsp;</td></tr><tr></tr></table>4
      """, ["– · Jan · Feb · März", "Hecht · – · – · frei", "Aal · frei", "4"]
    ),
    // A line break at the end of a cell does not part it from the next one.
    (
      "<table><tr><td>1<br> </td><td></td><td><p>2</p></td><td><div>3</div></td><td>4</td></tr></table>5",
      ["1 · – · 2 · 3 · 4", "5"]
    ),
    // One with two lines.
    ("<table><tr><td>1<br>2</td><td>3</td></tr></table>", ["1", "2 · 3"]),
    // A table in a table, and tags that are not closed.
    (
      "<table><tr><td>1</td><td><table><tr><td>2</td><td>3</td></tr></table></td></tr></table>4",
      ["1", "2 · 3", "4"]
    ),
    ("<table><tr><td>1<td>2<tr><td>3</table>4", ["1 · 2", "3", "4"]),
  ])
  func aTableIsReadRowByRow(source: String, lines: [String]) throws {
    #expect(try paragraphs(source).map { String($0.characters) } == lines)
  }

  @Test func aCellWithAPictureAloneIsNotEmpty() throws {
    let source = #"""
      <table><tr><td><img src="\#(InventedNewsPage.picture("hecht"))"></td><td>Hecht</td></tr></table>
      """#

    #expect(
      try article(InventedArticlePage.page(text: source)).parts == [
        .picture(InventedNewsPage.address(ofPicture: "hecht")), .paragraph("Hecht"),
      ])
  }

  @Test func whatStandsAroundTheTextComesInTheOrderOfThePage() throws {
    let article = try article(
      InventedArticlePage.page(
        subtitle: "Zwölf Helfer am Werk", byline: "Erika Muster vom 20.12.2026",
        picture: InventedNewsPage.picture("steg"), caption: "Der neue Steg",
        text: #"Vorher <img src="\#(InventedNewsPage.picture("vorher"))">und nachher"#))

    #expect(
      article.parts == [
        .paragraph(try styled("**Zwölf Helfer am Werk**")),
        .smallPrint("Erika Muster vom 20.12.2026"),
        .picture(InventedNewsPage.address(ofPicture: "steg")),
        .smallPrint(try styled("*Der neue Steg*")),
        .paragraph("Vorher"),
        .picture(InventedNewsPage.address(ofPicture: "vorher")), .paragraph("und nachher"),
      ])
  }

  @Test func anArticleWithoutAPictureHasNone() throws {
    #expect(try article(InventedArticlePage.page()).parts == [.paragraph("Der Steg ist fertig.")])
  }

  /// The site's own small images, and a picture from elsewhere, are none.
  @Test func anImageThatIsNoPictureOfTheNewsIsSkipped() throws {
    let source = #"<img src="04logo/trans.gif"><img src="https://www.example.com/a.jpg"><img>Text"#

    #expect(try paragraphs(source) == ["Text"])
  }

  /// The day in the list is that of the News item. The one on the page is that on
  /// which somebody wrote the text.
  @Test(arguments: [
    ("24.12.2026", "Erika Muster vom 20.12.2026", "24. Dezember 2026"),
    (nil, "Erika Muster vom 1.2.2026", "1. Februar 2026"),
    (nil, "Erika Muster vom 31.02.2026", nil), (nil, "Erika Muster vom", nil), (nil, nil, nil),
  ])
  func itsDateIsThatOfTheListOrElseOfThePage(list: String?, page: String?, day: String?) throws {
    let page = InventedArticlePage.page(
      byline: page, picture: InventedNewsPage.picture("steg"), caption: "Am 3.4.2025",
      text: "Am 5.6.2025")

    #expect(try article(page, day: list).germanDay == day)
  }

  /// The page has the byline in brackets, and also where a part of it is missing.
  @Test(arguments: [
    ("E. Muster (Jugend) vom 1.2.2026", "E. Muster (Jugend) vom 1.2.2026"),
    ("Erika Muster vom ", "Erika Muster"), ("Erika Muster", "Erika Muster"), ("&nbsp;", nil),
  ])
  func itsBylineIsReadWithoutTheBrackets(byline: String, smallPrint: AttributedString?) throws {
    let parts = try article(InventedArticlePage.page(byline: byline)).parts

    #expect(
      parts == (smallPrint.map { [.smallPrint($0)] } ?? []) + [.paragraph("Der Steg ist fertig.")])
  }

  @Test func itsTitleIsPlainAndOnOneLine() throws {
    let page = InventedArticlePage.page(title: "Zwei<br /> <i>Zeilen</i> &amp; mehr")

    #expect(try article(page).title == "Zwei Zeilen & mehr")
  }

  /// The site answers with an Article without title and text where it has none with
  /// that number. A text of pictures alone is one that only the web page can show.
  @Test func aPageWithoutATitleOrATextIsAnError() {
    let picture = InventedNewsPage.picture("steg")
    let pages =
      [
        InventedArticlePage.page(title: "", text: ""),
        InventedArticlePage.page(title: " ", text: "Text"),
        InventedArticlePage.page(text: ""), InventedArticlePage.page(text: "<br /> &nbsp;<b></b>"),
        InventedArticlePage.page(
          byline: "Erika Muster vom 20.12.2026", picture: picture, caption: "Der Steg", text: ""),
        InventedArticlePage.page(text: #"<img src="\#(picture)">"#),
        InventedArticlePage.page(cell: ""), InventedArticlePage.page(cell: "Text ohne Titel"),
        InventedNewsPage.page(InventedNewsPage.row()), Data([0xFF, 0xD8, 0xFF, 0x00]),
      ]
      + ["", "Wartungsarbeiten", "<table id=anfang>", "<table id=anfang><td>", "<", "<!--"]
      .map { Data($0.utf8) }

    for page in pages {
      #expect(throws: ArticlePage.Unreadable.self) { try article(page) }
    }
  }

  @Test func aPageThatBreaksOffIsReadUpToThere() throws {
    let page = InventedArticlePage.page(text: "Der Steg ist fertig.<br />Ab so")
    let end = try #require(page.range(of: Data("Ab so".utf8))?.upperBound)

    let parts = try article(page.prefix(upTo: end)).parts

    #expect(parts == [.paragraph("Der Steg ist fertig."), .paragraph("Ab so")])
  }

  /// No page keeps the app busy for long.
  @Test(
    .timeLimit(.minutes(1)),
    arguments: [
      "<", "<!--", "<a ", "&", "<b>", "<b>x", "<div>", "<div>x", "<table>", "<td>x", "<br>x", "x ",
      "<a href=x>x</a>", "<table><tr><td>x</td><td>",
    ])
  func aLargeTextIsReadInOneGo(piece: String) throws {
    let text = String(repeating: piece, count: 200_000 / piece.count)

    #expect(try article(InventedArticlePage.page(text: "Anfang<br>" + text)).title.isEmpty == false)
  }

  /// The text of an Article with that source, as its paragraphs.
  private func paragraphs(_ source: String) throws -> [AttributedString] {
    try article(InventedArticlePage.page(text: source)).parts.map { part in
      guard case .paragraph(let text) = part else { throw NoParagraph() }
      return text
    }
  }

  private struct NoParagraph: Error {}

  /// The words and styles of the Markdown, with every space.
  private func styled(_ markdown: Substring) throws -> AttributedString {
    try AttributedString(
      markdown: String(markdown), options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)
    )
  }

  /// Reads the page as that of a News item with this day in the list.
  private func article(_ page: Data, day: String? = "24.12.2026") throws -> Article {
    let list = InventedNewsPage.page(InventedNewsPage.row(date: day))
    return try ArticlePage.article(in: page, of: #require(try NewsPage.items(in: list).first))
  }
}
