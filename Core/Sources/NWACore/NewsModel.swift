import CoreGraphics
import Foundation
import Observation

/// What the tab of the News items shows.
@MainActor @Observable
public final class NewsModel {
  public enum Content: Equatable {
    /// The list is on its way, and none is kept.
    case loading
    /// The News items, newest first, with the time the list is from, and with a
    /// message where the last load brought no newer one.
    case items([NewsItem], asOf: String, failure: String?)
    /// No list is kept, and the last load brought none.
    case nothing(title: String, text: String)
  }

  /// How long ago the last answer has to be, in seconds, before the tab loads the
  /// list again.
  private static let pause: TimeInterval = 15 * 60

  public private(set) var content = Content.loading
  /// The round of tries for the pictures. Each list that loads begins the next one,
  /// in which a picture that did not load is worth another try.
  public private(set) var pictureRound = 0

  @ObservationIgnored private let seams: Seams
  @ObservationIgnored private let kept: KeptNews
  @ObservationIgnored private var list: NewsList?
  /// When the club's website last answered, be it without a list. A load without an
  /// answer does not count, so that the tab tries again as soon as it opens the
  /// next time.
  @ObservationIgnored private var lastAnswer: Date?
  @ObservationIgnored private var load: Task<Void, Never>?

  /// Starts with the list that is kept.
  public init(launch: Launch) {
    seams = launch.seams
    kept = KeptNews(in: launch.seams.storage)
    list = kept.listAtLaunch
    lastAnswer = list?.loadedAt
    if let list { content = .items(list) }
  }

  /// Loads the list where the last answer is old enough, as each time the tab opens.
  public func open() async {
    if let lastAnswer {
      // Less than none where the clock was set back since.
      let age = seams.now().timeIntervalSince(lastAnswer)
      if (0..<Self.pause).contains(age) { return }
    }
    await refresh()
  }

  /// Loads the list at once, as a pull does, or waits for the load under way. It
  /// goes on where the task that asked for it is cancelled.
  public func refresh() async {
    if load == nil {
      load = Task {
        await loadList()
        load = nil
      }
    }
    await load?.value
  }

  /// The picture of the News item, from the ones that are kept or else from the
  /// club's website. It is none where the item has none or it does not load.
  public func picture(of item: NewsItem) async -> CGImage? {
    guard let address = item.picture else { return nil }
    if let data = await kept.picture(at: address), let picture = await Self.picture(from: data) {
      return picture
    }
    guard let data = try? await seams.network.data(from: address),
      let picture = await Self.picture(from: data)
    else { return nil }
    await kept.keep(data, from: address)
    return picture
  }

  private func loadList() async {
    if list == nil { content = .loading }
    do {
      let page = try await seams.network.data(from: NewsPage.address)
      let arrival = seams.now()
      lastAnswer = arrival
      let list = NewsList(items: try await Self.items(in: page), loadedAt: arrival)
      self.list = list
      content = .items(list)
      pictureRound += 1
      await kept.keep(list)
    } catch {
      if error is UnusableAnswer { lastAnswer = seams.now() }
      content = list.map { .items($0, failure: Self.failure) } ?? Self.nothing
    }
  }

  @concurrent private static func items(in page: Data) async throws -> [NewsItem] {
    try NewsPage.items(in: page)
  }

  @concurrent private static func picture(from data: Data) async -> CGImage? {
    PictureReader.picture(from: data, longestSide: 600)
  }

  private static let failure = "Neue Nachrichten lassen sich gerade nicht laden."
  private static let nothing = Content.nothing(
    title: "Keine Nachrichten",
    text: """
      Die Nachrichten der NWA lassen sich gerade nicht laden. Prüfe die Verbindung zum Internet, \
      und versuche es noch einmal.
      """)
}

extension NewsModel.Content {
  fileprivate static func items(_ list: NewsList, failure: String? = nil) -> Self {
    .items(list.items, asOf: "Stand: \(list.loadedAt.germanDayAndTime)", failure: failure)
  }
}
