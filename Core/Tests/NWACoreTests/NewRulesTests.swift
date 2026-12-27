import Foundation
import NWACore
import Observation
import Synchronization
import Testing

/// The map while the app downloads a later document (ADR 0003). Each document here is
/// valid, and holds one Water whose Rules tell it from the others.
@MainActor @Suite("New Rules without an update of the app")
struct NewRulesTests {
  private let network = InventedNetwork()
  private let clock = Clock(Date(timeIntervalSince1970: 1_813_053_600))  // 15 June 2027, 12:00.
  private let storage = InventedStorage.folder()

  /// It never waits for the answer: what it holds shows until the new Rules are there.
  @Test func theMapAndAnOpenWaterChangeToTheNewRulesOnceTheyAreThere() async throws {
    network.answer(RuleBookDocument.address, with: try document(2, .closed))
    let map = try map(shippedWith: document(1, .open))
    map.open(505)
    #expect(status(on: map) == .open)
    #expect(network.asked.isEmpty)

    network.duringTheNextLoad {
      #expect(status(on: map) == .open)
      #expect(map.openSheet?.look == .status(.open))
    }
    await map.askForNewRules()

    #expect(status(on: map) == .closed)
    #expect(map.openSheet?.number == 505)
    #expect(map.openSheet?.look == .status(.closed))
    #expect(network.asked == [RuleBookDocument.address])
  }

  @Test func aPickedDayStaysWithTheNewRules() async throws {
    network.answer(RuleBookDocument.address, with: try document(2, .closed))
    let map = try map(shippedWith: document(1, .open))
    map.pick(try Date("2027-07-03T12:00:00+02:00", strategy: .iso8601))
    map.open(505)
    let day = map.shownDay

    await map.askForNewRules()

    #expect(map.shownDay == day)
    #expect(map.openSheet?.pickedDay == "Samstag, 3. Juli 2027")
    #expect(map.openSheet?.look == .status(.closed))
  }

  /// What reads it, such as the open page "Info", hears of the change.
  @Test func infoNamesTheNewRuleBookOnceItIsThere() async throws {
    network.answer(RuleBookDocument.address, with: try document(2, .closed))
    let map = try map(shippedWith: document(1, .open))
    let changes = Mutex(0)

    let before = withObservationTracking {
      map.info(appVersion: "1.2.3")
    } onChange: {
      changes.withLock { $0 += 1 }
    }
    await map.askForNewRules()

    #expect(before.sections[1].texts.first == "Regelwerk: Saison 2027, Version 1")
    #expect(
      map.info(appVersion: "1.2.3").sections[1].texts.first
        == "Regelwerk: Saison 2027, Version 2")
    #expect(changes.withLock(\.self) == 1)
  }

  /// By the old Rules, nothing changes before midnight. By the new ones, the Water closes
  /// at sunset, a tenth of a second after they are there.
  @Test(.timeLimit(.minutes(1)))
  func whileTheAppIsOpenTheMapFollowsTheNewRulesToTheirNextTurn() async throws {
    let sunset = try Date("2027-06-15T19:52:00Z", strategy: .iso8601)
    clock.now = sunset - 0.1
    let atNight = [InventedRuleBook.rule("ban", atNight: true)]
    network.answer(RuleBookDocument.address, with: try document(2, rules: atNight))
    let map = try map(shippedWith: document(1, .open))
    let inFront = Task { await map.stayCurrent() }
    // Time for the map to wait for midnight.
    network.duringTheNextLoad { try? await Task.sleep(for: .milliseconds(50)) }

    await map.askForNewRules()
    #expect(status(on: map) == .open)
    clock.now = sunset
    while status(on: map) != .closed { try await Task.sleep(for: .milliseconds(10)) }

    inFront.cancel()
    await inFront.value
  }

  // MARK: Downloads that count

  @Test(arguments: [(4, Status.open), (5, .closed), (6, .closed)])
  func aDownloadCountsWhereItIsNotOlderThanWhatTheAppHolds(version: Int, then: Status)
    async throws
  {
    network.answer(RuleBookDocument.address, with: try document(version, .closed))
    let map = try map(shippedWith: document(5, .open))

    await map.askForNewRules()

    #expect(status(on: map) == then)
    #expect(map.message == nil)
  }

  @Test("a download that is of no use is dropped without a message", arguments: Useless.allCases)
  func oneOfNoUseIsDropped(_ useless: Useless) async throws {
    network.answer(
      RuleBookDocument.address, with: try useless.answer(inPlaceOf: document(2, .closed)))
    let map = try map(shippedWith: document(1, .open))

    await map.askForNewRules()

    #expect(network.asked.count == 1)
    #expect(status(on: map) == .open)
    #expect(map.message == nil)
    #expect(map.notice == nil)
    #expect(status(on: try self.map(shippedWith: document(1, .open))) == .open)
  }

  /// It has one byte less than what is too large.
  @Test func oneOfTheLargestSizeCounts() async throws {
    let largest = try document(2, .closed).padded(to: 999_999)
    network.answer(RuleBookDocument.address, with: largest)
    let map = try map(shippedWith: document(1, .open))

    await map.askForNewRules()

    #expect(status(on: map) == .closed)
  }

  @Test func whereTheAppCannotReadItsOwnADownloadTakesItsPlace() async throws {
    let map = try map(shippedWith: Data())
    #expect(map.message != nil)
    #expect(map.pins.isEmpty)

    network.answer(RuleBookDocument.address, with: try document(1, .closed))
    await map.askForNewRules()

    #expect(map.message == nil)
    #expect(status(on: map) == .closed)
  }

  // MARK: The newest document the app has

  /// It is the download or, after an update of the app, the one that ships with it. Of
  /// two of the same version it is the download, which came later.
  @Test(arguments: [(1, Status.closed), (2, .closed), (3, .open)])
  func theAppStartsWithTheNewestDocumentItHas(shipped: Int, status: Status) async throws {
    network.answer(RuleBookDocument.address, with: try document(2, .closed))
    try await map(shippedWith: document(1, .open)).askForNewRules()

    network.answer(RuleBookDocument.address, with: nil)
    #expect(self.status(on: try map(shippedWith: document(shipped, .open))) == status)
  }

  @Test(arguments: [Data(), Data("{}".utf8), Data("broken".utf8), nil])
  func aKeptDownloadThatCanNoLongerBeReadGivesWayToTheShippedDocument(content: Data?)
    async throws
  {
    let download = try document(2, .closed)
    network.answer(RuleBookDocument.address, with: download, tag: "two")
    try await map(shippedWith: document(1, .open)).askForNewRules()

    #expect(!InventedStorage.files(in: storage).isEmpty)
    try InventedStorage.replaceFiles(in: storage) { content ?? $0.dropLast($0.count / 2) }
    var map = try map(shippedWith: document(1, .open))
    #expect(status(on: map) == .open)
    #expect(map.message == nil)

    // It is loaded again, though it has not changed.
    try await askAgain(on: &map, after: Self.sixHours)
    #expect(status(on: map) == .closed)
    #expect(network.loaded == [download, download])
  }

  /// As on a phone without room: here a file is in the place of the folder.
  @Test func whereNothingCanBeKeptTheNewRulesShowAllTheSame() async throws {
    try Data().write(to: storage)
    network.answer(RuleBookDocument.address, with: try document(2, .closed))
    let map = try map(shippedWith: document(1, .open))

    await map.askForNewRules()

    #expect(status(on: map) == .closed)
    #expect(status(on: try self.map(shippedWith: document(1, .open))) == .open)
  }

  // MARK: How often the app asks

  /// The six hours hold beyond the end of the app, and whatever the answer was.
  @Test(arguments: [true, false], [Answer.newRules, .noDocument, .failure])
  func itAsksAgainAfterSixHours(startsAnew: Bool, answer: Answer) async throws {
    let shipped = try document(1, .open)
    let shippedAgain = startsAnew ? shipped : nil
    switch answer {
    case .newRules: network.answer(RuleBookDocument.address, with: try document(2, .closed))
    case .noDocument: network.answer(RuleBookDocument.address, with: Data("Sorry".utf8))
    case .failure: network.answer(RuleBookDocument.address, with: .failure(.status(503)))
    }
    var map = try map(shippedWith: shipped)
    await map.askForNewRules()

    try await askAgain(on: &map, after: Self.sixHours - 1, startingAnewWith: shippedAgain)
    #expect(network.asked.count == 1)

    try await askAgain(on: &map, after: 1, startingAnewWith: shippedAgain)
    #expect(network.asked.count == 2)
  }

  enum Answer { case newRules, noDocument, failure }

  /// A clock set back does not hold the next ask up.
  @Test func anAnswerFromTheFutureDoesNotCount() async throws {
    network.answer(RuleBookDocument.address, with: try document(2, .closed))
    let map = try map(shippedWith: document(1, .open))
    await map.askForNewRules()
    clock.now -= 1

    await map.askForNewRules()

    #expect(network.asked.count == 2)
  }

  /// Back in reach of the network, the app does not wait for the six hours.
  @Test func withoutTheNetworkNothingChangesAndTheAppAsksTheNextTime() async throws {
    let map = try map(shippedWith: document(1, .open))
    await map.askForNewRules()
    #expect(status(on: map) == .open)
    #expect(map.message == nil)
    #expect(map.notice == nil)

    network.answer(RuleBookDocument.address, with: try document(2, .closed))
    await map.askForNewRules()

    #expect(status(on: map) == .closed)
  }

  @Test(arguments: [true, false])
  func aDocumentThatHasNotChangedIsNotLoadedAgain(startsAnew: Bool) async throws {
    let shipped = try document(1, .open)
    let shippedAgain = startsAnew ? shipped : nil
    let (second, third) = (try document(2, .closed), try document(3, .open))
    network.answer(RuleBookDocument.address, with: second, tag: "two")
    var map = try map(shippedWith: shipped)
    await map.askForNewRules()

    for _ in 0..<2 {
      try await askAgain(on: &map, after: Self.sixHours, startingAnewWith: shippedAgain)
      #expect(status(on: map) == .closed)
    }
    #expect(network.asked.count == 3)
    #expect(network.loaded == [second])

    network.answer(RuleBookDocument.address, with: third, tag: "three")
    try await askAgain(on: &map, after: Self.sixHours, startingAnewWith: shippedAgain)
    #expect(status(on: map) == .open)
    #expect(network.loaded == [second, third])
  }

  /// Nor is one that the app has dropped, whatever it has against it.
  @Test(arguments: [true, false], Useless.allCases)
  func aDroppedDownloadIsNotLoadedAgainUntilItChanges(startsAnew: Bool, useless: Useless)
    async throws
  {
    let shipped = try document(1, .open)
    let shippedAgain = startsAnew ? shipped : nil
    let whole = try document(2, .closed)
    network.answer(
      RuleBookDocument.address, with: try useless.answer(inPlaceOf: whole), tag: "two")
    var map = try map(shippedWith: shipped)
    await map.askForNewRules()
    let loadedOnce = network.loaded

    try await askAgain(on: &map, after: Self.sixHours, startingAnewWith: shippedAgain)
    #expect(network.asked.count == 2)
    #expect(network.loaded == loadedOnce)
    #expect(status(on: map) == .open)

    network.answer(RuleBookDocument.address, with: whole, tag: "three")
    try await askAgain(on: &map, after: Self.sixHours, startingAnewWith: shippedAgain)
    #expect(status(on: map) == .closed)
  }

  /// The app keeps its own, also once it has started anew.
  @Test func aDroppedDownloadLeavesTheOneBeforeInUse() async throws {
    let (shipped, second) = (try document(1, .open), try document(2, .closed))
    network.answer(RuleBookDocument.address, with: second, tag: "two")
    var map = try map(shippedWith: shipped)
    await map.askForNewRules()

    network.answer(RuleBookDocument.address, with: Data("broken".utf8), tag: "three")
    for _ in 0..<2 {
      try await askAgain(on: &map, after: Self.sixHours, startingAnewWith: shipped)
      #expect(status(on: map) == .closed)
    }
    #expect(network.loaded == [second, Data("broken".utf8)])
  }

  /// The app before held version 1, and the updated one ships with version 3. It may take
  /// what the one before has dropped, and no longer has a download that is older now.
  @Test(arguments: [(0, 2, Status.open), (2, 2, .open), (4, 1, .closed)])
  func anUpdatedAppLoadsWhatItDoesNotUseOnceMore(version: Int, loads: Int, then: Status)
    async throws
  {
    let download = try document(version, .closed)
    network.answer(RuleBookDocument.address, with: download, tag: "a")
    var map = try map(shippedWith: document(1, .open))
    await map.askForNewRules()

    for _ in 0..<2 {
      try await askAgain(on: &map, after: Self.sixHours, startingAnewWith: document(3, .open))
      #expect(status(on: map) == then)
    }
    #expect(network.loaded == Array(repeating: download, count: loads))
  }

  @Test func twoAsksAtTheSameTimeAreOne() async throws {
    network.answer(RuleBookDocument.address, with: try document(2, .closed))
    let map = try map(shippedWith: document(1, .open))

    async let one: Void = map.askForNewRules()
    async let other: Void = map.askForNewRules()
    _ = await (one, other)

    #expect(network.asked.count == 1)
    #expect(status(on: map) == .closed)
  }

  private static let sixHours: TimeInterval = 6 * 60 * 60

  /// Asks for new Rules once that time has passed, where given on the map of an app that
  /// has started anew by then, with the document it ships with.
  private func askAgain(
    on map: inout MapModel, after time: TimeInterval, startingAnewWith shipped: Data? = nil
  ) async throws {
    clock.now += time
    if let shipped { map = try self.map(shippedWith: shipped) }
    await map.askForNewRules()
  }

  /// The Status of the Water that tells the documents apart.
  private func status(on map: MapModel) -> Status? {
    guard case .status(let status) = map.pins.first(where: { $0.number == 505 })?.look
    else { return nil }
    return status
  }

  /// A valid document of that version, in which the Water has that Status.
  private func document(_ version: Int, _ status: Status) throws -> Data {
    try document(version, rules: status == .closed ? [InventedRuleBook.rule("ban")] : [])
  }

  private func document(_ version: Int, rules: [[String: Any]]) throws -> Data {
    try InventedRuleBook.document(
      version: version,
      seasons: [
        2027: InventedRuleBook.clubsWaters(replacing: InventedRuleBook.water(505, rules: rules))
      ])
  }

  /// The map of an app that has just started.
  private func map(shippedWith document: Data) throws -> MapModel {
    MapModel(
      launch: Launch(
        seams: Seams(now: { clock.now }, network: network, storage: storage),
        documentData: document))
  }
}

/// An answer that brings no document for an app that holds one of version 1.
enum Useless: CaseIterable {
  case empty, webPage, cutOff, tooLarge, unknownFormat, withoutAWater, withoutARuleBook
  case withASeasonInNoCalendar, older, missing, muchTooLarge

  /// The answer, made from a document that the app would use, which has version 2.
  func answer(inPlaceOf document: Data) throws -> Result<Data, UnusableAnswer> {
    switch self {
    case .empty: .success(Data())
    case .webPage: .success(Data("<html></html>".utf8))
    case .cutOff: .success(document.dropLast(20))
    case .tooLarge: .success(document.padded(to: 1_000_000))
    case .unknownFormat:
      .success(
        try InventedRuleBook.document(
          format: 2, version: 2, seasons: [2027: InventedRuleBook.clubsWaters()]))
    case .withoutAWater:
      .success(
        try InventedRuleBook.document(
          version: 2, seasons: [2027: Array(InventedRuleBook.clubsWaters().dropFirst())]))
    case .withoutARuleBook: .success(try InventedRuleBook.document(version: 2, seasons: [:]))
    case .withASeasonInNoCalendar:
      .success(
        try InventedRuleBook.document(
          version: 2,
          seasons: [
            2027: InventedRuleBook.clubsWaters(), 1_000_000: InventedRuleBook.clubsWaters(),
          ],
          // Without a day, which would be a fault in that year.
          predatorRules: [InventedRuleBook.rule("rods-and-bait")]))
    case .older:
      .success(
        try InventedRuleBook.document(
          version: 0, seasons: [2027: InventedRuleBook.clubsWaters()]))
    case .missing: .failure(.status(404))
    case .muchTooLarge: .failure(.size)
    }
  }
}

extension Data {
  /// The same document with blanks at its end, so that it has that many bytes.
  fileprivate func padded(to count: Int) -> Data {
    self + Data(repeating: 0x20, count: count - self.count)
  }
}
