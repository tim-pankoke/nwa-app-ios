import UIKit
import XCTest

/// The journey through the club's news, on invented News items and pictures
/// drawn by code.
final class NewsTests: XCTestCase {
  override func setUp() {
    continueAfterFailure = false
  }

  @MainActor
  func testTheNewsItemsAnArticleAndTheWayBack() throws {
    let app = XCUIApplication()
    app.launchArguments = [
      "--now", "2026-12-24T14:10:00+01:00", "--empty-storage", "--answers", try answers(),
    ]
    app.launch()

    let map = app.tabBars.buttons["Karte"]
    XCTAssertTrue(map.waitForExistence(timeout: 30))
    XCTAssertTrue(map.isSelected, "the app does not open on the map")
    XCTAssertEqual(app.tabBars.buttons.count, 2)

    app.tabBars.buttons["News"].tap()
    let items = Self.items.map { item in
      app.cells.containing(NSPredicate(format: "label BEGINSWITH %@", item.title)).firstMatch
    }
    XCTAssertTrue(items[0].waitForExistence(timeout: 10))
    XCTAssertTrue(app.staticTexts["Stand: 24. Dezember 2026 um 14:10"].exists)
    for (item, next) in zip(items, items.dropFirst()) {
      XCTAssertLessThan(item.frame.minY, next.frame.minY, "the order is not the page's")
    }
    XCTAssertTrue(items.allSatisfy(\.isHittable))
    try app.performAccessibilityAudit(for: .dynamicType)
    screenshot("08-news")

    items[0].tap()
    let original = "Original auf der Website der NWA"
    let texts = [
      Self.items[0].title, "23. Dezember 2026", "Zwölf Helfer am Werk", "Der neue Steg",
      "Der Steg am Südufer ist fertig.",
      "Wo im Frühjahr noch Schilf stand, ist nun Platz für zwölf Angler. "
        + "Alle Stege zeigt die Übersichtskarte.",
      "Tag · Arbeit", "Samstag · Pfähle setzen", "Sonntag · Bretter schrauben", original,
    ]
    XCTAssertTrue(app.staticTexts[texts[0]].waitForExistence(timeout: 10))
    XCTAssertEqual(self.texts(in: app.scrollViews.firstMatch), texts)
    try app.performAccessibilityAudit(for: .dynamicType)
    screenshot("09-article")

    // The menu of a selection has more than the one of a text copied as a whole.
    let word = CGVector(dx: 0.35, dy: 0.5)
    app.textViews[texts[4]].firstMatch.coordinate(withNormalizedOffset: word).doubleTap()
    XCTAssertTrue(app.menuItems["Nachschlagen"].waitForExistence(timeout: 10))

    app.buttons[original].tap()
    closeSafarisView(on: "nwaev.de", in: app)
    // The link is all there is on the last line of its paragraph, which a text view
    // a pixel too short leaves out. The picture above, 4 by 3, puts the edges of the
    // text halfway between two pixels, where rounding can cost it that pixel.
    app.links["Übersichtskarte"].tap()
    closeSafarisView(on: "example.com", in: app)

    app.navigationBars.buttons["News"].tap()
    XCTAssertTrue(items[1].waitForExistence(timeout: 10))
    // This one's Article has no text: the original opens, and leads back to the list.
    items[1].tap()
    closeSafarisView(on: "nwaev.de", in: app)
    XCTAssertTrue(items[1].waitForExistence(timeout: 10))
    XCTAssertTrue(items[1].isHittable)
  }

  /// The texts on that element, in the order in which VoiceOver reads them.
  @MainActor
  private func texts(in element: XCUIElement) -> [String] {
    let types = [XCUIElement.ElementType.staticText, .textView].map(\.rawValue)
    let isText = NSPredicate(format: "elementType IN %@ AND label != ''", types)
    return element.descendants(matching: .any).matching(isText).allElementsBoundByIndex
      .map(\.label)
  }

  private typealias Item = (title: String, date: String, excerpt: String, picture: UIColor?)

  /// What the page of the first item's Article has below its title, in the
  /// structure of the club's. The second one's has nothing, and the others have no
  /// page.
  private static let article = """
    <div class="txt11"><b>Zwölf Helfer am Werk</b><br /></div>\
    <div class="txt10"><img src="\(picture(0))" width=620><br /><i>Der neue Steg</i></div>\
    <div class="txt11">Der Steg am <b>Südufer</b> ist fertig.<br /><br />\
    Wo im Frühjahr noch Schilf stand, ist nun Platz für zwölf Angler. Alle Stege zeigt die \
    <a href="https://www.example.com/karte">Übersichtskarte</a>.\
    <table><tr><td>Tag</td><td>Arbeit</td></tr>\
    <tr><td>Samstag</td><td>Pfähle setzen</td></tr>\
    <tr><td>Sonntag</td><td>Bretter schrauben</td></tr></table></div>
    """

  /// The address of the item's picture on the club's website.
  private static func picture(_ index: Int) -> String {
    "00/script_bild.php?schub=10&bild=\(index).jpg"
  }

  private static let items: [Item] = [
    (
      "Neuer Steg am Mustersee", "23.12.2026",
      "Der Steg am Südufer ist fertig. Zwölf Mitglieder haben an drei Tagen Pfähle gesetzt und...",
      .systemTeal
    ),
    (
      "Jugendgruppe: Termine für das Frühjahr", "12.12.2026",
      "Die Jugendgruppe trifft sich ab März wieder an jedem ersten Samstag. Wer mitmachen will,...",
      nil
    ),
    (
      "Aufräumen am Musterbach", "28.11.2026",
      "30 Helferinnen und Helfer haben das Ufer gesäubert. Danach gab es Suppe für alle...",
      .systemOrange
    ),
  ]

  /// The answers of the club's website: the page with the items, in the
  /// structure of the club's, their pictures, and the Articles of the first two.
  private func answers() throws -> String {
    var answers: [String: Data] = [:]
    var rows = ""
    for (index, item) in Self.items.enumerated() {
      let link = #"<a href="index.php?section=artikel&id=\#(index + 1)&M=11">"#
      var image = ""
      if let color = item.picture {
        let source = Self.picture(index)
        image = #"<img src="\#(source)" width=180>"#
        answers["https://www.nwaev.de/\(source)"] = picture(color)
      }
      rows += """
        <tr><td>\(link)\(image)</a></td><td><div><b>\(item.title)</b><br />\
        <span>[ \(item.date) ]</span>&nbsp;&nbsp;\(item.excerpt)[ \(link)mehr</a> ]</div></td></tr>
        """
    }
    answers["https://www.nwaev.de/index.php?section=nachr"] = Data(
      "<html><body><table>\(rows)</table></body></html>".utf8)
    for (index, text) in [Self.article, ""].enumerated() {
      answers["https://www.nwaev.de/index.php?section=artikel&id=\(index + 1)"] = Data(
        """
        <html><body><table id="anfang"><tr><td><div class="txt12"><b>\(Self.items[index].title)</b>\
        </div>\(text)</td></tr><tr><td><a href="#anfang">Anfang</a></td></tr></table></body></html>
        """.utf8)
    }
    return String(decoding: try JSONEncoder().encode(answers), as: UTF8.self)
  }

  /// A shore under a sky of that colour.
  private func picture(_ color: UIColor) -> Data {
    let format = UIGraphicsImageRendererFormat()
    format.scale = 1
    let size = CGSize(width: 320, height: 240)
    return UIGraphicsImageRenderer(size: size, format: format).jpegData(withCompressionQuality: 0.8)
    { context in
      color.setFill()
      context.fill(CGRect(origin: .zero, size: size))
      UIColor.systemIndigo.setFill()
      context.fill(CGRect(x: 0, y: 150, width: 320, height: 90))
      UIColor.systemYellow.setFill()
      context.cgContext.fillEllipse(in: CGRect(x: 200, y: 40, width: 60, height: 60))
    }
  }
}
