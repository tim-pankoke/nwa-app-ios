import Foundation
import Observation

/// What the map shows, and the Water that is open on it, at the moment it was
/// last worked out.
@MainActor @Observable
public final class MapModel {
  /// A message on the map, above the pins.
  public struct Notice: Equatable, Sendable {
    public let text: String
    /// The web page that says more, if there is one.
    public let link: WebLink?
  }

  public private(set) var pins: [WaterPin] = []
  /// The lines of the rivers that fill a good part of the screen, which are none
  /// until the map has said how far it is zoomed in.
  public private(set) var lines: [DrawnLine] = []
  /// The part of the map it opens on: all Waters, with room around them.
  public private(set) var start = MapRegion.club
  /// What the app has to say in the place of pins.
  public private(set) var message: String?
  /// Says that the year has no Rule book, or that the general Predator Rule holds on
  /// the day.
  public private(set) var notice: Notice?
  /// The sheet of the Water that is open, or none.
  public private(set) var openSheet: WaterSheet?

  @ObservationIgnored private let now: @Sendable () -> Date
  @ObservationIgnored private var document: RuleBookDocument?
  /// The Waters as the pins show them.
  @ObservationIgnored private var waters: [WaterAtMoment] = []
  @ObservationIgnored private var scale: MapScale?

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
    waters = ruleBook?.waters(at: moment) ?? []
    pins = waters.map(WaterPin.init)
    updateLines()
    let day = Day(of: moment)
    notice =
      ruleBook?.season == day.year
      ? Notice(of: ruleBook?.predatorRules ?? [], on: day) : Notice(noRulesFor: day.year)
    if let openSheet { open(openSheet.number, at: moment) }
  }

  /// Keeps what the map shows right while the app is in front: works it out anew
  /// now, at each midnight in Berlin, and at sunrise and sunset where a Rule holds
  /// at night only, until its task ends. Every change by date or weekday falls on
  /// a midnight, as does the turn of the year.
  public func stayCurrent() async {
    while !Task.isCancelled {
      let moment = now()
      update(at: moment)
      // From the moment it worked with, so that no turn slips by unseen.
      let turn =
        document?.ruleBook(on: moment)?.nextTurn(after: moment) ?? Day(of: moment).next.start
      try? await Task.sleep(for: .seconds(turn.timeIntervalSince(now())))
    }
  }

  /// Takes in how far the map is zoomed in: how many metres of it a point of the
  /// screen shows.
  public func zoom(toMetresPerPoint metresPerPoint: Double) {
    let scale = MapScale(metresPerPoint: metresPerPoint)
    guard scale != self.scale else { return }
    self.scale = scale
    updateLines()
  }

  private func updateLines() {
    guard let document, let scale else { return }
    lines = waters.flatMap { water in
      water.drawnLines(along: document.lines(of: water.water), at: scale)
    }
  }

  /// Whom the map has to name for its lines, while it shows any.
  public var creditOfLines: String? { lines.isEmpty ? nil : document?.creditOfLines }

  /// How far from the place of a pin a tap still means it, in points of the screen.
  private static let tapReachToAPinInPoints = 22.0
  /// How far from a line a tap still means it, in points of the screen.
  private static let tapReachToALineInPoints = 16.0

  /// Takes in a tap on the map: it opens the Water with the closest pin within the
  /// reach of a finger or, where there is none, with the closest line. A tap beside
  /// them closes the Water that is open.
  public func tap(at place: Place) {
    guard let scale else { return }
    let plane = Plane(around: place)
    let pins = pins.map { ($0.number, plane.point($0.place).length) }
    let lines = lines.map {
      ($0.water, plane.course(through: $0.points).nearest(to: .zero).distance)
    }
    let closest =
      Self.closest(of: pins, within: Self.tapReachToAPinInPoints * scale.metresPerPoint)
      ?? Self.closest(of: lines, within: Self.tapReachToALineInPoints * scale.metresPerPoint)
    if let closest { open(closest) } else { close() }
  }

  /// The number of the Water at the shortest of these distances in metres, or none
  /// where each is longer than the reach.
  private static func closest(
    of waters: [(number: Int, distance: Double)], within reach: Double
  ) -> Int? {
    waters.filter { $0.distance <= reach }.min { $0.distance < $1.distance }?.number
  }

  /// Opens the Water with that number.
  public func open(_ number: Int) { open(number, at: now()) }

  private func open(_ number: Int, at moment: Date) {
    openSheet = document?.ruleBook(on: moment)?.water(number, at: moment).map(WaterSheet.init)
  }

  /// Closes the Water that is open.
  public func close() { openSheet = nil }
}

extension MapModel.Notice {
  /// The notice on lures, or none where none of the Predator Rules holds on the day.
  fileprivate init?(of predatorRules: [Rule], on day: Day) {
    let notice = predatorRules.lureNotice(on: day, beginning: "An den meisten Gewässern")
    guard let notice else { return nil }
    self.init(text: notice.text, link: nil)
  }

  fileprivate init(noRulesFor year: Int) {
    text = RuleBook.noRules(for: year)
    link = WebLink(title: "Website der NWA", address: ClubsWebsite.address)
  }
}
