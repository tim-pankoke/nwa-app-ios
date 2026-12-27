import CoreGraphics
import Foundation
import Observation

/// What the Article of a News item shows while it is open.
@MainActor @Observable
public final class ArticleModel {
  public enum Content: Equatable {
    /// The Article is on its way, and none is kept.
    case loading
    case article(Article)
    /// None is kept, and the website answered without one that the app can read:
    /// the original opens in its place.
    case webPage
    /// None is kept, and no answer came.
    case nothing(title: String, text: String)
  }

  public private(set) var content = Content.loading
  /// The address of the original, the page of the Article on the club's website.
  public var original: URL { item.original }

  @ObservationIgnored private let item: NewsItem
  @ObservationIgnored private let network: any Network
  @ObservationIgnored private let kept: KeptNews
  @ObservationIgnored private let pictures: ClubsPictures
  @ObservationIgnored private let load = SingleLoad()
  /// Whether the club's website has answered since the Article was opened, be it
  /// without an Article.
  @ObservationIgnored private var hasAnswer = false

  init(of item: NewsItem, network: any Network, kept: KeptNews, pictures: ClubsPictures) {
    self.item = item
    self.network = network
    self.kept = kept
    self.pictures = pictures
  }

  /// Shows the Article: the kept one at once, until the website's is there. It
  /// asks the website until it has answered once, so a further try is one more
  /// call.
  public func open() async {
    if !hasAnswer { await load.run { await self.loadArticle() } }
  }

  /// The picture of the Article at that address, or none where it does not load.
  public func picture(at address: URL) async -> CGImage? {
    await pictures.picture(at: address, longestSide: 1200)
  }

  private func loadArticle() async {
    if let article = await kept.article(of: item) {
      content = .article(article)
    } else {
      content = .loading
    }
    do {
      let page = try await network.data(from: original)
      hasAnswer = true
      let article = try await Self.article(in: page, of: item)
      // First, so that its pictures count as those of a News item.
      await kept.keep(article, page: page, of: item)
      content = .article(article)
    } catch {
      if error is UnusableAnswer { hasAnswer = true }
      // The kept one stays.
      if case .article = content { return }
      content = hasAnswer ? .webPage : Self.nothing
    }
  }

  @concurrent private static func article(in page: Data, of item: NewsItem) async throws -> Article
  {
    try ArticlePage.article(in: page, of: item)
  }

  private static let nothing = Content.nothing(
    title: "Nachricht nicht geladen",
    text: """
      Um eine Nachricht zum ersten Mal zu öffnen, braucht die App das Internet. Prüfe die \
      Verbindung, und versuche es noch einmal.
      """)
}
