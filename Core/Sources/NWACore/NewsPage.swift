import Foundation
import RegexBuilder

/// The page of the club's website that lists its latest News items, newest first.
public enum NewsPage {
  /// The page has no News item, or is another one.
  public struct Unreadable: Error {}

  static let address = ClubsWebsite.page(["section": "nachr"])

  /// Reads the News items out of the page, in its order. Each is a row of a
  /// table. A row without a title or without the link to its one Article is no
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
      picture = picture ?? attributes["src"].flatMap(ClubsWebsite.picture(at:))
    case .opening("b", _) where part == .beforeTitle: part = .title
    case .closing("b") where part == .title: part = title.isBlank ? .beforeTitle : .text
    case .opening(let name, _), .closing(let name):
      // Every other tag parts the words before and after it, as a line break does.
      if !["b", "i", "u", "em", "strong", "span", "font"].contains(name) { add(" ") }
    }
  }

  /// The words of the link to the Article, "mehr", are not the News item's.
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
    let bracket = Regex {
      #/\[ ?/#
      Date.clubsDay
      #/ ?\] ?/#
    }
    if let match = excerpt.prefixMatch(of: bracket) {
      day = match.1
      excerpt.removeSubrange(match.range)
    }
    // The brackets that stood around "mehr".
    excerpt.replace(/\s?\[ ?\]$/, with: "")
    return NewsItem(
      id: id, title: title.withSingleSpaces, day: day, excerpt: excerpt, picture: picture)
  }

  private static func article(at link: String?) -> Int? {
    guard let address = link.flatMap(ClubsWebsite.address(of:)),
      let query = URLComponents(url: address, resolvingAgainstBaseURL: false)?.queryItems,
      query.contains(URLQueryItem(name: "section", value: "artikel"))
    else { return nil }
    return query.first { $0.name == "id" }?.value.flatMap(Int.init)
  }
}
