import CoreGraphics
import Foundation
import NWACore
import Synchronization
import Testing

@MainActor @Suite("The article that is open")
struct ArticleModelTests {
  private let network = InventedNetwork()
  private let storage = InventedStorage.folder()

  @Test func itLoadsWhenItOpens() async throws {
    let article = try await loadedNews(with: 7).article(of: item(7))
    network.answer(InventedArticlePage.address(ofItem: 7), with: page("Der Steg ist fertig."))
    #expect(article.content == .loading)

    await article.open()

    #expect(texts(of: article) == ["Der Steg ist fertig."])
    #expect(network.asked == [list, InventedArticlePage.address(ofItem: 7)])
    #expect(article.original == InventedArticlePage.address(ofItem: 7))
  }

  /// As when the User comes back from the other tab.
  @Test func oneThatHasLoadedDoesNotLoadAgainWhileItIsOpen() async throws {
    let article = try await loadedNews(with: 7).article(of: item(7))
    network.answer(InventedArticlePage.address(ofItem: 7), with: page("Der Steg ist fertig."))
    await article.open()

    await article.open()

    #expect(network.asked == [list, InventedArticlePage.address(ofItem: 7)])
  }

  @Test func oneOpenedBeforeIsThereWithoutTheNetwork() async throws {
    let news = try await loadedNews(with: 7, 8)
    try await openAndGoBack(7, in: news, page: page("Der Steg ist fertig."))
    network.answer(InventedArticlePage.address(ofItem: 7), with: nil)

    // Also once the app has started anew, and once the list has loaded again.
    #expect(try await openedTexts(of: 7, in: news) == ["Der Steg ist fertig."])
    #expect(try await openedTexts(of: 7, in: self.news()) == ["Der Steg ist fertig."])
    await news.refresh()
    #expect(try await openedTexts(of: 7, in: news) == ["Der Steg ist fertig."])
  }

  @Test func theKeptOneShowsUntilTheNewOneIsThere() async throws {
    let news = try await loadedNews(with: 7)
    try await openAndGoBack(7, in: news, page: page("Am Samstag."))
    network.answer(InventedArticlePage.address(ofItem: 7), with: page("Am Sonntag."))
    let article = try news.article(of: item(7))

    network.duringTheNextLoad { #expect(texts(of: article) == ["Am Samstag."]) }
    await article.open()

    #expect(texts(of: article) == ["Am Sonntag."])
    network.answer(InventedArticlePage.address(ofItem: 7), with: nil)
    #expect(try await openedTexts(of: 7, in: news) == ["Am Sonntag."])
  }

  /// Without the network, with an answer that is none, and with one that has no
  /// article.
  @Test(
    arguments: [
      nil, .failure(.status(503)), .failure(.size), .success(Data("Wartungsarbeiten".utf8)),
      .success(InventedArticlePage.page(title: "", text: "")),
    ] as [Result<Data, UnusableAnswer>?])
  func theKeptOneStaysWhereNoOtherLoads(answer: Result<Data, UnusableAnswer>?) async throws {
    let news = try await loadedNews(with: 7)
    try await openAndGoBack(7, in: news, page: page("Der Steg ist fertig."))
    if let answer {
      network.answer(InventedArticlePage.address(ofItem: 7), with: answer)
    } else {
      network.answer(InventedArticlePage.address(ofItem: 7), with: nil)
    }

    for _ in 1...2 { #expect(try await openedTexts(of: 7, in: news) == ["Der Steg ist fertig."]) }
  }

  @Test func oneNeverOpenedSaysThatItNeedsTheNetworkUntilATryWorks() async throws {
    let article = try await loadedNews(with: 7).article(of: item(7))

    await article.open()
    #expect(
      article.content
        == .nothing(
          title: "Nachricht nicht geladen",
          text: """
            Um eine Nachricht zum ersten Mal zu öffnen, braucht die App das Internet. Prüfe die \
            Verbindung, und versuche es noch einmal.
            """))

    network.answer(InventedArticlePage.address(ofItem: 7), with: page("Der Steg ist fertig."))
    network.duringTheNextLoad { #expect(article.content == .loading) }
    await article.open()
    #expect(texts(of: article) == ["Der Steg ist fertig."])
  }

  /// Without a text, or with an answer that has no page for the app, where another
  /// try may never help.
  @Test(
    arguments: [
      .success(InventedArticlePage.page(picture: InventedNewsPage.picture("plakat"), text: "")),
      .success(Data("Wartungsarbeiten".utf8)), .failure(.status(403)), .failure(.status(503)),
      .failure(.size),
    ] as [Result<Data, UnusableAnswer>])
  func oneThatTheAppCannotReadOpensAsTheWebPage(answer: Result<Data, UnusableAnswer>) async throws {
    let news = try await loadedNews(with: 7)
    let kept = InventedStorage.files(in: storage)
    let article = try news.article(of: item(7))
    network.answer(InventedArticlePage.address(ofItem: 7), with: answer)

    await article.open()
    #expect(article.content == .webPage)

    // Once is enough, and there is nothing of it to keep.
    await article.open()
    #expect(network.asked == [list, InventedArticlePage.address(ofItem: 7)])
    #expect(InventedStorage.files(in: storage) == kept)
  }

  @Test func oneWhoseItemLeavesTheListIsDeletedWithItsPicture() async throws {
    let news = try await loadedNews(with: 7, 8)
    let (leaves, stays) = (page("Sieben", picture: "leaves"), page("Acht", picture: "stays"))
    let (leavingPicture, stayingPicture) = (
      InventedPicture.data(shade: 0.2), InventedPicture.data(shade: 0.8)
    )
    for (id, page, name, picture) in [
      (7, leaves, "leaves", leavingPicture), (8, stays, "stays", stayingPicture),
    ] {
      let address = InventedNewsPage.address(ofPicture: name)
      network.answer(address, with: picture)
      let article = try await openAndGoBack(id, in: news, page: page)
      #expect(await article.picture(at: address) != nil)
    }
    let before = InventedStorage.files(in: storage)
    #expect(before.contains(leaves) && before.contains(leavingPicture))

    network.answer(list, with: listPage(9, 8))
    await news.refresh()

    let kept = InventedStorage.files(in: storage)
    #expect(kept.contains(stays) && kept.contains(stayingPicture))
    #expect(!kept.contains(leaves) && !kept.contains(leavingPicture))
  }

  @Test func oneWhoseItemLeavesTheListWhileItLoadsShowsAndIsNotKept() async throws {
    let news = try await loadedNews(with: 7)
    let article = try news.article(of: item(7))
    let page = page("Der Steg ist fertig.")
    network.answer(InventedArticlePage.address(ofItem: 7), with: page)
    network.duringTheNextLoad {
      network.answer(list, with: listPage(8))
      await news.refresh()
    }

    await article.open()

    #expect(texts(of: article) == ["Der Steg ist fertig."])
    #expect(!InventedStorage.files(in: storage).contains(page))
  }

  /// The picture of an article is mostly that of its News item in the list, and
  /// then loads only once.
  @Test(arguments: ["steg", "ein-anderes"])
  func itsPictureLoadedBeforeIsThereWithoutTheNetwork(name: String) async throws {
    network.answer(list, with: listPage(7, picture: "steg"))
    network.answer(InventedNewsPage.address(ofPicture: "steg"), with: InventedPicture.data())
    network.answer(InventedNewsPage.address(ofPicture: name), with: InventedPicture.data())
    let news = news()
    await news.open()
    let item = try item(7, picture: "steg")
    #expect(await news.picture(of: item) != nil)
    let article = try await openAndGoBack(7, in: news, page: page("Text", picture: name))
    #expect(await article.picture(at: InventedNewsPage.address(ofPicture: name)) != nil)
    network.answer(InventedNewsPage.address(ofPicture: name), with: nil)

    // Also once the app has started anew.
    let later = self.news().article(of: item)
    #expect(await later.picture(at: InventedNewsPage.address(ofPicture: name)) != nil)
    #expect(network.asked.count { $0 == InventedNewsPage.address(ofPicture: name) } == 1)
  }

  /// As wide as the phone's screen at most, where the pictures of the list are
  /// small.
  @Test(arguments: [(1200, 800, 1200), (1201, 800, 1200), (800, 600, 800)])
  func itsPictureHas1200PixelsAtMost(width: Int, height: Int, shownWidth: Int) async throws {
    let article = try await loadedNews(with: 7).article(of: item(7))
    network.answer(
      InventedNewsPage.address(ofPicture: "steg"),
      with: InventedPicture.data(width: width, height: height))

    let picture = try #require(
      await article.picture(at: InventedNewsPage.address(ofPicture: "steg")))

    #expect(picture.width == shownWidth)
  }

  /// SwiftUI cancels the task of a view that leaves the screen.
  @Test func aLoadGoesOnWhereTheArticleIsLeft() async throws {
    let article = try await loadedNews(with: 7).article(of: item(7))
    network.answer(InventedArticlePage.address(ofItem: 7), with: page("Der Steg ist fertig."))
    let opening = Mutex<Task<Void, Never>?>(nil)
    network.duringTheNextLoad {
      opening.withLock { $0 }?.cancel()
      try? await Task.sleep(for: .milliseconds(1))
      #expect(!Task.isCancelled)
    }

    let task = Task { await article.open() }
    opening.withLock { $0 = task }
    await task.value

    #expect(texts(of: article) == ["Der Steg ist fertig."])
  }

  /// As on a phone without room: here a file is in the place of the folder.
  @Test func whereNothingCanBeKeptItShowsAllTheSame() async throws {
    try Data().write(to: storage)

    let news = try await loadedNews(with: 7)
    try await openAndGoBack(7, in: news, page: page("Der Steg ist fertig."))

    #expect(try await openedTexts(of: 7, in: news) == ["Der Steg ist fertig."])
  }

  private let list = InventedNewsPage.address

  private func page(_ text: String, picture: String? = nil) -> Data {
    InventedArticlePage.page(picture: picture.map(InventedNewsPage.picture), text: text)
  }

  private func listPage(_ ids: Int..., picture: String? = nil) -> Data {
    let picture = picture.map(InventedNewsPage.picture)
    return InventedNewsPage.page(
      ids.map { InventedNewsPage.row(id: $0, picture: picture) }.joined())
  }

  private func item(_ id: Int, picture: String? = nil) throws -> NewsItem {
    try #require(try NewsPage.items(in: listPage(id, picture: picture)).first)
  }

  private func news() -> NewsModel {
    NewsModel(launch: Launch(seams: Seams(now: { .now }, network: network, storage: storage)))
  }

  /// The tab with these News items.
  private func loadedNews(with ids: Int...) async throws -> NewsModel {
    network.answer(
      list, with: InventedNewsPage.page(ids.map { InventedNewsPage.row(id: $0) }.joined()))
    let news = news()
    await news.open()
    return news
  }

  @discardableResult
  private func openAndGoBack(_ id: Int, in news: NewsModel, page: Data) async throws -> ArticleModel
  {
    network.answer(InventedArticlePage.address(ofItem: id), with: page)
    let article = try news.article(of: item(id))
    await article.open()
    return article
  }

  /// The texts of the article, opened anew.
  private func openedTexts(of id: Int, in news: NewsModel) async throws -> [String]? {
    let article = try news.article(of: item(id))
    await article.open()
    return texts(of: article)
  }

  private func texts(of model: ArticleModel) -> [String]? {
    guard case .article(let article) = model.content else { return nil }
    return article.parts.compactMap { part in
      guard case .paragraph(let text) = part else { return nil }
      return String(text.characters)
    }
  }
}
