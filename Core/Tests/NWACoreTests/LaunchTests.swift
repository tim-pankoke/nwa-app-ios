import Foundation
import NWACore
import Testing

@Suite("The launch")
struct LaunchTests {
  @Test func withoutArgumentsTheAppHasItsOwnRuleBookClockAndStorage() throws {
    let launch = launch()

    #expect(try launch.document() == RuleBookDocument(data: RuleBookDocument.shippedData()))
    #expect(abs(launch.seams.now().timeIntervalSinceNow) < 5)
    #expect(launch.seams.storage == .applicationSupportDirectory)
  }

  @Test func aTestFixesTheClock() throws {
    let launch = launch("--now", "2027-07-01T12:00:00+02:00")

    let noonInBerlin = try Date("2027-07-01T10:00:00Z", strategy: .iso8601)
    #expect(launch.seams.now() == noonInBerlin)
  }

  @Test func aTestTakesTheNetworkAway() async throws {
    let address = try #require(URL(string: "https://www.example.com"))

    #expect(try await launch().seams.network.data(from: address) == Data("answer".utf8))
    await #expect(throws: NoNetwork.Unreachable.self) {
      try await launch("--without-network").seams.network.data(from: address)
    }
  }

  @Test func aTestBringsTheAnswersOfTheNetwork() async throws {
    let address = try #require(URL(string: "https://www.example.com/a?b=c&d=e"))
    let answers = try JSONEncoder().encode([address.absoluteString: Data("invented".utf8)])
    let launch = launch("--answers", String(decoding: answers, as: UTF8.self))

    #expect(try await launch.seams.network.data(from: address) == Data("invented".utf8))
    await #expect(throws: NoNetwork.Unreachable.self) {
      try await launch.seams.network.data(from: address.appending(path: "other"))
    }
  }

  @Test func aTestStoresInAFolderOfItsOwn() {
    let one = launch("--empty-storage").seams.storage
    let other = launch("--empty-storage").seams.storage

    #expect(one != .applicationSupportDirectory)
    #expect(one != other)
  }

  @MainActor @Test func aTestStartsWithTheNoticeOnTheAppConfirmed() {
    #expect(AppNoticeModel(launch: launch("--empty-storage")).notice != nil)
    #expect(
      AppNoticeModel(launch: launch("--empty-storage", "--app-notice-confirmed")).notice == nil)
  }

  @Test func aTestBringsAnInventedRuleBook() throws {
    let invented = try InventedRuleBook.document(version: 7)
    let launch = launch("--rule-book", String(decoding: invented, as: UTF8.self))

    #expect(try launch.document() == RuleBookDocument(data: invented))
  }

  /// A test with a mistyped argument stops, and does not run on the real clock.
  @Test(arguments: [
    ["NWA", "--now", "tomorrow"], ["NWA", "--now"], ["NWA", "--rule-book"],
    ["NWA", "--answers", "none"], ["NWA", "--answers"],
  ])
  func anArgumentWithoutItsValueStopsTheApp(arguments: [String]) async {
    await #expect(processExitsWith: .failure) { [arguments] in
      _ = Launch(arguments: arguments, network: NoNetwork())
    }
  }

  private func launch(_ arguments: String...) -> Launch {
    Launch(arguments: ["/path/to/NWA"] + arguments, network: AnsweringNetwork())
  }
}

/// A network that gives every address the same answer.
private struct AnsweringNetwork: Network {
  func content(at address: URL, unlessTagged tag: String?) async throws -> WebContent? {
    WebContent(data: Data("answer".utf8), tag: nil)
  }
}
