import Foundation

/// The page of the club's website that lists its latest News items, newest first.
public enum NewsPage {
  /// The page has no News item, or is another one.
  public struct Unreadable: Error {}

  static let address = ClubsWebsite.page(["section": "nachr"])

  /// Reads the News items out of the page, in its order. Each is a row of a
  /// table. A row without a title or without the link to its one article is no
  /// News item and is skipped, and so is what else the page has.
  public static func items(in page: Data) throws(Unreadable) -> [NewsItem] {
    var items: [NewsItem] = []
    var row = Row()
    for token in HTMLTokens(page) {
      if token.isTag("tr") {
        if let item = row.item { items.append(item) }
        row = Row()
      } else {
        row.add(token)
      }
    }
    if let item = row.item { items.append(item) }
    var known: Set<Int> = []
    items = items.filter { known.insert($0.id).inserted }
    guard !items.isEmpty else { throw Unreadable() }
    return items
  }
}

/// What a row of the page's table has, as far as it is read.
private struct Row {
  /// The title is the first text in bold, and the text follows it.
  private enum Part { case beforeTitle, title, text }

  private var part = Part.beforeTitle
  private var title = ""
  private var text = ""
  private var picture: URL?
  private var articles: Set<Int> = []
  private var isInArticleLink = false

  mutating func add(_ token: HTMLTokens.Token) {
    switch token {
    case .text(let text): add(text)
    case .opening("a", let attributes):
      guard let article = Self.article(at: attributes["href"]) else { break }
      articles.insert(article)
      isInArticleLink = true
    case .closing("a"): isInArticleLink = false
    case .opening("img", let attributes):
      picture = picture ?? Self.picture(at: attributes["src"])
    case .opening("b", _) where part == .beforeTitle: part = .title
    case .closing("b") where part == .title: part = title.isBlank ? .beforeTitle : .text
    case .opening(let name, _), .closing(let name):
      // Every other tag parts the words before and after it, as a line break does.
      if !["b", "i", "u", "em", "strong", "span", "font"].contains(name) { add(" ") }
    }
  }

  /// The words of the link to the article, "mehr", are not the News item's.
  private mutating func add(_ words: String) {
    switch part {
    case .beforeTitle: break
    case .title: title += words
    case .text: if !isInArticleLink { text += words }
    }
  }

  var item: NewsItem? {
    guard part == .text, articles.count == 1, let id = articles.first else { return nil }
    var excerpt = text.withSingleSpaces
    var day: Date?
    if let date = excerpt.prefixMatch(of: /\[ ?(\d{1,2})\.(\d{1,2})\.(\d{4}) ?\] ?/) {
      day = Self.day(date.1, date.2, date.3)
      excerpt.removeSubrange(date.range)
    }
    // The brackets that stood around "mehr".
    excerpt.replace(/\s?\[ ?\]$/, with: "")
    return NewsItem(
      id: id, title: title.withSingleSpaces, day: day, excerpt: excerpt, picture: picture)
  }

  private static func day(_ day: Substring, _ month: Substring, _ year: Substring) -> Date? {
    let date = DateComponents(
      calendar: .berlin, year: Int(year), month: Int(month), day: Int(day))
    return date.isValidDate ? date.date : nil
  }

  private static func article(at link: String?) -> Int? {
    guard let address = link.flatMap(ClubsWebsite.address(of:)),
      let query = URLComponents(url: address, resolvingAgainstBaseURL: false)?.queryItems,
      query.contains(URLQueryItem(name: "section", value: "artikel"))
    else { return nil }
    return query.first { $0.name == "id" }?.value.flatMap(Int.init)
  }

  /// The address of a picture of the news. The page's others are its layout's.
  private static func picture(at source: String?) -> URL? {
    guard let address = source.flatMap(ClubsWebsite.address(of:)),
      address.lastPathComponent == "script_bild.php"
    else { return nil }
    return address
  }
}

extension HTMLTokens.Token {
  /// Whether it is the opening or the closing tag of that name.
  fileprivate func isTag(_ name: String) -> Bool {
    switch self {
    case .opening(name, _), .closing(name): true
    default: false
    }
  }
}

extension String {
  fileprivate var isBlank: Bool { allSatisfy(\.isWhitespace) }

  /// With one space for each run of spaces and line breaks, and none at the ends.
  fileprivate var withSingleSpaces: String {
    split(whereSeparator: \.isWhitespace).joined(separator: " ")
  }
}
