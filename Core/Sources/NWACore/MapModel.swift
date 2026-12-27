import Foundation
import Observation

/// What the map shows, and the Water that is open on it, at the moment it was
/// last worked out.
@MainActor @Observable
public final class MapModel {
  /// A message on the map, above the pins.
  public struct Notice: Equatable, Sendable {
    public let text: String
    public let link: WebLink
  }

  public private(set) var pins: [WaterPin] = []
  /// The part of the map it opens on: all Waters, with room around them.
  public private(set) var start = MapRegion.club
  /// What the app has to say in the place of pins.
  public private(set) var message: String?
  /// Says that the year has no Rule book, where it has none.
  public private(set) var notice: Notice?
  /// The sheet of the Water that is open, or none.
  public private(set) var openSheet: WaterSheet?

  @ObservationIgnored private let now: @Sendable () -> Date
  @ObservationIgnored private var document: RuleBookDocument?

  public init(launch: Launch) {
    now = launch.seams.now
    do {
      document = try launch.document()
    } catch {
      message = "Das Regelwerk der App lässt sich nicht lesen."
    }
    update()
    start = MapRegion(around: pins.map(\.place)) ?? .club
  }

  /// Works out anew what the map and the open sheet show at this moment.
  public func update() { update(at: now()) }

  private func update(at moment: Date) {
    guard let document else { return }
    let ruleBook = document.ruleBook(on: moment)
    pins =
      ruleBook.map { ruleBook in
        ruleBook.waters.map { WaterPin($0, in: ruleBook, at: moment) }
      } ?? []
    let year = Day(of: moment).year
    notice = ruleBook?.season == year ? nil : Notice(noRulesFor: year)
    if let openSheet { open(openSheet.number, at: moment) }
  }

  /// Keeps what the map shows right while the app is in front: works it out anew
  /// now and at each midnight in Berlin, until its task ends. Every change by
  /// date or weekday falls on a midnight, as does the turn of the year.
  public func stayCurrent() async {
    while !Task.isCancelled {
      let moment = now()
      update(at: moment)
      // From the moment it worked with, so that no midnight slips by unseen.
      let untilMidnight = Day(of: moment).next.start.timeIntervalSince(now())
      try? await Task.sleep(for: .seconds(untilMidnight))
    }
  }

  /// Opens the Water with that number, as a tap on its pin does.
  public func open(_ number: Int) { open(number, at: now()) }

  private func open(_ number: Int, at moment: Date) {
    guard let ruleBook = document?.ruleBook(on: moment),
      let water = ruleBook.waters.first(where: { $0.number == number })
    else {
      openSheet = nil
      return
    }
    openSheet = WaterSheet(water, in: ruleBook, at: moment)
  }

  /// Closes the Water that is open.
  public func close() { openSheet = nil }
}

extension MapModel.Notice {
  fileprivate init(noRulesFor year: Int) {
    text = RuleBook.noRules(for: year)
    link = WebLink(title: "Website der NWA", address: URL(string: "https://www.nwaev.de")!)
  }
}
