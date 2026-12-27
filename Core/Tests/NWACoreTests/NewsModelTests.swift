import Foundation
import NWACore
import Synchronization
import Testing

@MainActor @Suite("The tab of the News items")
struct NewsModelTests {
  private let network = InventedNetwork()
  private let clock = InventedClock()
  /// With a space in its path, as the app's own has one.
  private let storage = URL.temporaryDirectory.appending(path: "Storage \(UUID().uuidString)")
  private let list = URL(string: "https://www.nwaev.de/index.php?section=nachr")!

  @Test func itLoadsTheListWhenItOpens() async {
    network.answer(list, with: page(3, 1))
    let news = news()
    #expect(news.content == .loading)
    #expect(network.asked.isEmpty)

    await news.open()

    #expect(ids(of: news) == [3, 1])
    #expect(network.asked == [list])
  }

  @Test func itOpensAgainWithoutALoadFor15Minutes() async {
    network.answer(list, with: page(1))
    let news = news()
    await news.open()
    network.answer(list, with: page(2, 1))

    clock.advance(by: .seconds(15 * 60 - 1))
    await news.open()
    #expect(ids(of: news) == [1])

    clock.advance(by: .seconds(1))
    await news.open()
    #expect(ids(of: news) == [2, 1])
    #expect(network.asked.count == 2)
  }

  @Test func aPullLoadsAtOnce() async {
    network.answer(list, with: page(1))
    let news = news()
    await news.open()
    network.answer(list, with: page(2, 1))

    await news.refresh()

    #expect(ids(of: news) == [2, 1])
  }

  /// A clock set back does not hold the next load up.
  @Test func aListFromTheFutureIsLoadedAgain() async {
    network.answer(list, with: page(1))
    let news = news()
    await news.open()
    clock.advance(by: .seconds(-1))

    await news.open()

    #expect(network.asked.count == 2)
  }

  @Test func theKeptListShowsWhileANewOneLoads() async {
    network.answer(list, with: page(1))
    await news().open()
    clock.advance(by: .seconds(60 * 60))
    network.answer(list, with: page(2, 1))

    let news = news()
    let kept = NewsModel.Content.items(
      items(of: page(1)), asOf: "Stand: 24. Dezember 2026 um 14:10", failure: nil)
    #expect(news.content == kept)
    network.duringTheNextLoad { #expect(news.content == kept) }
    await news.open()

    #expect(
      news.content
        == .items(
          items(of: page(2, 1)), asOf: "Stand: 24. Dezember 2026 um 15:10", failure: nil))
  }

  /// The 15 minutes hold beyond the end of the app.
  @Test func aListKeptFromJustBeforeIsNotLoadedAgain() async {
    network.answer(list, with: page(1))
    await news().open()

    clock.advance(by: .seconds(15 * 60 - 1))
    await news().open()
    #expect(network.asked.count == 1)

    clock.advance(by: .seconds(1))
    await news().open()
    #expect(network.asked.count == 2)
  }

  /// Without the network, with a page that is something else, and with none in it.
  @Test(arguments: [nil, Data("Wartungsarbeiten".utf8), InventedNewsPage.page()])
  func whereNoListLoadsTheKeptOneStaysWithItsTime(answer: Data?) async {
    network.answer(list, with: page(1))
    let news = news()
    await news.open()
    clock.advance(by: .seconds(24 * 60 * 60))
    network.answer(list, with: answer)
    let stays = NewsModel.Content.items(
      items(of: page(1)), asOf: "Stand: 24. Dezember 2026 um 14:10",
      failure: "Neue Nachrichten lassen sich gerade nicht laden.")

    await news.open()
    #expect(news.content == stays)

    await news.refresh()
    #expect(news.content == stays)
    #expect(ids(of: self.news()) == [1])
  }

  @Test(arguments: [nil, Data("Wartungsarbeiten".utf8), InventedNewsPage.page()])
  func withNothingKeptItSaysSoUntilATryWorks(answer: Data?) async {
    network.answer(list, with: answer)
    let news = news()

    await news.open()
    #expect(
      news.content
        == .nothing(
          title: "Keine Nachrichten",
          text: """
            Die Nachrichten der NWA lassen sich gerade nicht laden. Prüfe die Verbindung zum \
            Internet, und versuche es noch einmal.
            """))

    network.answer(list, with: page(1))
    network.duringTheNextLoad { #expect(news.content == .loading) }
    await news.refresh()
    #expect(ids(of: news) == [1])
  }

  /// Back in reach of the network, the tab does not wait for the 15 minutes.
  @Test func aLoadWithoutAnAnswerDoesNotHoldTheNextOneUp() async {
    let news = news()
    await news.open()
    network.answer(list, with: page(1))

    await news.open()

    #expect(ids(of: news) == [1])
  }

  /// The website is asked at most every 15 minutes, whatever it answers.
  @Test(arguments: [
    Result<Data, UnusableAnswer>.success(Data("Wartungsarbeiten".utf8)),
    .failure(.status(503)), .failure(.size),
  ])
  func anAnswerWithoutAListHoldsTheNextLoadUp(answer: Result<Data, UnusableAnswer>) async {
    network.answer(list, with: answer)
    let news = news()
    await news.open()

    clock.advance(by: .seconds(15 * 60 - 1))
    await news.open()
    #expect(network.asked.count == 1)

    clock.advance(by: .seconds(1))
    await news.open()
    #expect(network.asked.count == 2)
  }

  @Test func aFailureIsForgottenOnceAListLoads() async {
    network.answer(list, with: page(1))
    let news = news()
    await news.open()
    network.answer(list, with: nil)
    await news.refresh()
    network.answer(list, with: page(1))

    await news.refresh()

    #expect(
      news.content
        == .items(items(of: page(1)), asOf: "Stand: 24. Dezember 2026 um 14:10", failure: nil))
  }

  @Test func aPullDuringALoadWaitsForThatOne() async {
    network.answer(list, with: page(1))
    let news = news()
    let pull = Mutex<Task<Void, Never>?>(nil)
    network.duringTheNextLoad {
      var hasBegun = false
      let task = Task {
        hasBegun = true
        await news.refresh()
      }
      pull.withLock { $0 = task }
      while !hasBegun { await Task.yield() }
    }

    await news.open()
    await pull.withLock { $0 }?.value

    #expect(ids(of: news) == [1])
    #expect(network.asked.count == 1)
  }

  /// SwiftUI cancels the task of a view that leaves the screen, and that of a
  /// pull when the list changes.
  @Test func aLoadGoesOnWhereItsTabIsLeft() async {
    network.answer(list, with: page(1))
    let news = news()
    let opening = Mutex<Task<Void, Never>?>(nil)
    network.duringTheNextLoad {
      opening.withLock { $0 }?.cancel()
      try? await Task.sleep(for: .milliseconds(1))
      #expect(!Task.isCancelled)
    }

    let task = Task { await news.open() }
    opening.withLock { $0 = task }
    await task.value

    #expect(ids(of: news) == [1])
  }

  /// As on a phone without room: here a file is in the place of the folder.
  @Test func whereNothingCanBeKeptTheListShowsAllTheSame() async throws {
    try Data().write(to: storage)
    network.answer(list, with: page(1))
    let news = news()

    await news.open()

    #expect(ids(of: news) == [1])
    #expect(self.news().content == .loading)
  }

  @Test func whatIsKeptStaysOutOfTheBackup() async throws {
    network.answer(list, with: page(1))
    await news().open()

    let key = URLResourceKey.isExcludedFromBackupKey
    let folders = try FileManager.default.contentsOfDirectory(
      at: storage, includingPropertiesForKeys: [key])
    #expect(!folders.isEmpty)
    for folder in folders {
      #expect(try folder.resourceValues(forKeys: [key]).isExcludedFromBackup == true)
    }
  }

  private func news() -> NewsModel {
    NewsModel(
      launch: Launch(seams: Seams(now: { clock.now }, network: network, storage: storage)))
  }

  private func items(of page: Data) -> [NewsItem] { (try? NewsPage.items(in: page)) ?? [] }

  private func page(_ ids: Int...) -> Data {
    InventedNewsPage.page(ids.map { InventedNewsPage.row(id: $0) }.joined())
  }

  private func ids(of news: NewsModel) -> [Int]? {
    guard case .items(let items, _, _) = news.content else { return nil }
    return items.map(\.id)
  }
}

/// A clock that a test sets.
private final class InventedClock: Sendable {
  /// 24 December 2026, 14:10 in Berlin.
  private let moment = Mutex(Date(timeIntervalSince1970: 1_798_117_800))

  var now: Date { moment.withLock { $0 } }

  func advance(by time: Duration) {
    moment.withLock { $0 += TimeInterval(time.components.seconds) }
  }
}
