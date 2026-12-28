import Foundation
import Observation

/// What the map shows, and the Water that is open on it: at the moment it was last
/// worked out, or on a Picked day.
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
  /// The day that all of it is for.
  public private(set) var shownDay: ShownDay?
  /// The sheet of the Water that is open, or none.
  public private(set) var openSheet: WaterSheet? {
    didSet { if openSheet == nil { staysAboveTheSheet = false } }
  }
  /// Whether the map keeps what it shows above the open sheet: once it has moved to a
  /// Water from the search or to the User's location, until the sheet closes. A tap that
  /// opens a Water leaves the map where it is.
  public private(set) var staysAboveTheSheet = false
  public private(set) var kindOfMap: KindOfMap
  /// Whether north is not at the top, by a degree or more. The map then has a compass.
  public private(set) var isTurned = false

  @ObservationIgnored private let now: @Sendable () -> Date
  @ObservationIgnored private let latestDocument: LatestDocument
  @ObservationIgnored private let keptKindOfMap: KeptKindOfMap
  @ObservationIgnored private let depthMaps: ClubsPictures
  @ObservationIgnored private let load = SingleLoad()
  /// What `stayCurrent` waits with for the next turn.
  @ObservationIgnored private var waitForTheTurn: Task<Void, Never>?
  /// The document that all of it comes from, or none where the app has none it can read.
  /// It is observed, so that an open page "Info" names the new one.
  private var document: RuleBookDocument?
  /// The Picked day, or none while the map shows today. It is stored nowhere, so
  /// that the app opens on today.
  @ObservationIgnored private var pickedDay: Day?
  /// The Waters as the pins and the lines show them.
  @ObservationIgnored private var waters: [WaterAtMoment] = []
  @ObservationIgnored private var scale: MapScale?

  public init(launch: Launch) {
    now = launch.seams.now
    latestDocument = LatestDocument(launch: launch)
    keptKindOfMap = KeptKindOfMap(in: launch.seams.storage)
    kindOfMap = keptKindOfMap.read()
    depthMaps = ClubsPictures(
      network: launch.seams.network, kept: KeptDepthMaps(in: launch.seams.storage))
    document = latestDocument.atLaunch
    if document == nil { message = "Das Regelwerk der App lässt sich nicht lesen." }
    update()
    start = MapRegion(around: pins.map(\.place)) ?? .club
  }

  /// Works out anew what the map and the open sheet show at this moment, or on the
  /// Picked day.
  public func update() { update(at: now()) }

  private func update(at now: Date) {
    guard let document else { return }
    let today = Day(of: now)
    // Also once the Picked day has come.
    if pickedDay == today { pickedDay = nil }
    shownDay = ShownDay(pickedDay: pickedDay, today: today, in: document)
    let moment = shownMoment(at: now)
    let (ruleBook, day) = (document.ruleBook(on: moment.date), moment.day)
    waters = ruleBook?.waters(at: moment) ?? []
    pins = waters.map(WaterPin.init)
    updateLines()
    notice =
      ruleBook?.season == day.year
      ? Notice(of: ruleBook?.predatorRules ?? [], on: day) : Notice(noRulesFor: day.year)
    if let openSheet { open(openSheet.number, at: moment) }
  }

  /// What the map shows at this moment: the Picked day, or the moment itself.
  private func shownMoment(at now: Date) -> ShownMoment {
    pickedDay.map(ShownMoment.init(pickedDay:)) ?? ShownMoment(now: now)
  }

  /// Shows the day that the moment lies in, on the map and in an open Water. Nothing
  /// changes where there is a hint against it.
  public func pick(_ moment: Date) {
    let (day, now) = (Day(of: moment), now())
    guard hint(againstPicking: day, today: Day(of: now)) == nil else { return }
    pickedDay = day
    update(at: now)
  }

  /// Why the day that the moment lies in cannot be picked, or none where it can: it
  /// has to be today, or a day of a Season that has a Rule book. The days to pick from
  /// have others where a year between two Seasons has none.
  public func hintAgainstPicking(_ moment: Date) -> String? {
    hint(againstPicking: Day(of: moment), today: Day(of: now()))
  }

  private func hint(againstPicking day: Day, today: Day) -> String? {
    guard let document, !document.hasRuleBook(for: day.year), day != today else { return nil }
    return RuleBook.noRules(for: day.year)
  }

  /// Shows today again.
  public func returnToToday() {
    pickedDay = nil
    update()
  }

  /// Asks for the latest document, as each time the app comes to the front. What the map
  /// shows stays until a newer one is there, and then changes to its Rules.
  public func askForNewRules() async {
    await load.run {
      guard let newer = await self.latestDocument.download() else { return }
      self.document = newer
      self.message = nil
      self.update()
      // The new Rules may turn earlier than the old ones.
      self.waitForTheTurn?.cancel()
    }
  }

  /// Keeps what the map shows right while the app is in front: works it out anew
  /// now, at each midnight in Berlin, and at sunrise and sunset where a Rule holds
  /// at night only, until its task ends. Every change by date or weekday falls on
  /// a midnight, as does the turn of the year. New Rules count from their arrival on.
  public func stayCurrent() async {
    while !Task.isCancelled {
      let moment = now()
      update(at: moment)
      // From the moment it worked with, so that no turn slips by unseen.
      let turn =
        document?.ruleBook(on: moment)?.nextTurn(after: moment) ?? Day(of: moment).next.start
      await wait(for: turn.timeIntervalSince(now()))
    }
  }

  /// Waits that many seconds, or until its task ends or new Rules are there.
  private func wait(for seconds: TimeInterval) async {
    let wait = Task { _ = try? await Task.sleep(for: .seconds(seconds)) }
    waitForTheTurn = wait
    await withTaskCancellationHandler {
      await wait.value
    } onCancel: {
      wait.cancel()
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

  /// Takes in where the top of the map points to, in degrees from north.
  public func turn(to heading: Double) { isTurned = (1...359).contains(heading) }

  private func updateLines() {
    guard let document, let scale else { return }
    lines = waters.flatMap { water in
      water.drawnLines(along: document.lines(of: water.water), at: scale)
    }
  }

  /// The notice for a text of that size. In a much larger one it gives way while the map
  /// stays above a sheet, or it would leave no room there. The sheet has its own.
  public func notice(inAMuchLargerText isMuchLarger: Bool) -> Notice? {
    isMuchLarger && staysAboveTheSheet ? nil : notice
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
  public func open(_ number: Int) { open(number, at: shownMoment(at: now())) }

  private func open(_ number: Int, at moment: ShownMoment) {
    guard let document else { return }
    openSheet = document.ruleBook(on: moment.date)?
      .water(number, at: moment, among: document.ruleBooks).map(WaterSheet.init)
  }

  /// Opens a Water that the search has found, and gives the part of the map to go to. It
  /// is none where the Water is no longer there, since new Rules have come.
  public func goTo(_ number: Int) -> MapRegion? {
    guard let document, let water = waters.first(where: { $0.water.number == number })?.water
    else { return nil }
    open(number)
    staysAboveTheSheet = true
    return MapRegion(for: water, along: document.lines(of: water))
  }

  /// Takes in that the map moves to the User's location, which only the map knows.
  public func goToTheUsersLocation() { staysAboveTheSheet = openSheet != nil }

  /// What loads the Depth map of the open sheet.
  public func depthMapModel(for depthMap: WaterSheet.DepthMap) -> DepthMapModel {
    DepthMapModel(at: depthMap.address, pictures: depthMaps)
  }

  /// What the page "Info" says, with the Rule book in use now.
  public func info(appVersion: String) -> Info {
    Info(document: document, at: now(), appVersion: appVersion)
  }

  /// Closes the Water that is open.
  public func close() { openSheet = nil }

  /// Switches between the map and the satellite view, also for the next launches.
  public func switchKindOfMap() {
    kindOfMap = kindOfMap.other
    keptKindOfMap.keep(kindOfMap)
  }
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
    link = .clubsWebsite
  }
}
