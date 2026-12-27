import Foundation

/// The page of the club's website that holds the article of one News item.
public enum ArticlePage {
  /// The page has no article with a text, or is another one.
  public struct Unreadable: Error {}

  /// Reads the article out of the page: what stands in the first cell of the
  /// table "anfang". The site's own navigation is around that cell. What the app
  /// does not know in it, it skips.
  public static func article(in page: Data, of item: NewsItem) throws(Unreadable) -> Article {
    var tokens = HTMLTokens(page)
    while let token = tokens.next(), !token.beginsArticlesTable {}
    while let token = tokens.next(), !token.isTag("td") {}
    var cell = Cell()
    // The tables within the cell that are open.
    var tables = 0
    while let token = tokens.next() {
      if case .opening("table", _) = token { tables += 1 }
      if token == .closing("table") { tables -= 1 }
      if tables < 0 || tables == 0 && (token.isTag("td") || token.isTag("tr")) { break }
      cell.add(token)
    }
    cell.endLine()
    guard !cell.title.isEmpty, cell.hasText else { throw Unreadable() }
    return Article(title: cell.title, day: item.day ?? cell.day, parts: cell.parts)
  }
}

/// What the cell of the article has, as far as it is read.
private struct Cell {
  /// What the text of a `div` is, by its class. The one of any other is the
  /// article's own.
  private enum Role: String {
    case title = "txt12"
    case byline = "txt9"
    case caption = "txt10"
    case text
  }

  /// The tags that end a line, beside those with a meaning of their own.
  private static let blocks: Set = [
    "br", "p", "ul", "ol", "li", "h1", "h2", "h3", "h4", "h5", "h6", "hr", "center",
    "blockquote", "pre",
  ]

  private(set) var title = ""
  /// The day that the byline names.
  private(set) var day: Date?
  private(set) var parts: [Article.Part] = []

  private var role = Role.text
  private var boldTags = 0
  private var italicTags = 0
  private var link: URL?
  private var line = AttributedString()
  /// What stands between the last word of the line and the next one, if any.
  private var gap: AttributedString?
  /// Whether the line ends before the next text, unless that is in another cell of
  /// the same row.
  private var hasBreak = false
  /// The cells that the row of a table has begun since its last text or picture.
  private var newCells = 0

  /// Whether there is more than the title, the small print and pictures.
  var hasText: Bool {
    parts.contains { if case .paragraph = $0 { true } else { false } }
  }

  mutating func add(_ token: HTMLTokens.Token) {
    switch token {
    case .text(let text): add(text)
    case .opening("b", _), .opening("strong", _): boldTags += 1
    case .closing("b"), .closing("strong"): boldTags = max(0, boldTags - 1)
    case .opening("i", _), .opening("em", _): italicTags += 1
    case .closing("i"), .closing("em"): italicTags = max(0, italicTags - 1)
    case .opening("a", let attributes):
      link = attributes["href"].flatMap(ClubsWebsite.webPage(of:))
    case .closing("a"): link = nil
    case .opening("img", let attributes):
      endLine()
      if let picture = attributes["src"].flatMap(ClubsWebsite.picture(at:)) {
        parts.append(.picture(picture))
        newCells = 0
      }
    case .opening("div", let attributes):
      begin(attributes["class"].flatMap(Role.init) ?? .text)
    case .closing("div"): begin(.text)
    case .opening("td", _), .opening("th", _):
      newCells += 1
      hasBreak = false
    case _ where token.isTag("tr") || token.isTag("table"):
      endLine()
      newCells = 0
    case .opening(let name, _), .closing(let name):
      if Self.blocks.contains(name) { hasBreak = true }
    }
  }

  private mutating func begin(_ role: Role) {
    if role != self.role { endLine() }
    self.role = role
    hasBreak = true
  }

  private mutating func add(_ text: String) {
    let words = text.withSingleSpaces
    if text.first?.isWhitespace == true { gap = gap ?? styled(" ") }
    guard !words.isEmpty else { return }
    if newCells > 0 { gap = " · " } else if hasBreak { endLine() }
    if let gap, !line.characters.isEmpty { line += gap }
    // An empty cell keeps its place, so that the next text stays in its own.
    line += AttributedString(String(repeating: "– · ", count: max(0, newCells - 1)))
    newCells = 0
    hasBreak = false
    line += styled(words)
    gap = text.last?.isWhitespace == true ? styled(" ") : nil
  }

  private func styled(_ text: String) -> AttributedString {
    var style: InlinePresentationIntent = []
    if boldTags > 0 { style.insert(.stronglyEmphasized) }
    if italicTags > 0 { style.insert(.emphasized) }
    var styled = AttributedString(text)
    if !style.isEmpty { styled.inlinePresentationIntent = style }
    styled.link = link
    return styled
  }

  mutating func endLine() {
    defer {
      line = AttributedString()
      gap = nil
      hasBreak = false
    }
    guard !line.characters.isEmpty else { return }
    switch role {
    case .title: title += (title.isEmpty ? "" : " ") + String(line.characters)
    case .byline: addByline(String(line.characters))
    case .caption: parts.append(.smallPrint(line))
    case .text: parts.append(.paragraph(line))
    }
  }

  /// Adds a line such as "( Erika Muster vom 20.12.2026 )", in which the name or
  /// the day can be missing.
  private mutating func addByline(_ line: String) {
    let byline = line.replacing(/^\(\s?|\s?\)$/, with: "").replacing(/\s?vom$/, with: "")
    if let date = byline.firstMatch(of: /(\d{1,2})\.(\d{1,2})\.(\d{4})/) {
      day = .berlin(day: date.1, month: date.2, year: date.3)
    }
    if !byline.isEmpty { parts.append(.smallPrint(AttributedString(byline))) }
  }
}

extension HTMLTokens.Token {
  fileprivate var beginsArticlesTable: Bool {
    guard case .opening("table", let attributes) = self else { return false }
    return attributes["id"] == "anfang"
  }
}
