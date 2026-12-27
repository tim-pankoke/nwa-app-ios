import Foundation
import NWACore
import Testing

@Suite("The adapter for the network")
struct WebNetworkTests {
  /// With more time than the app gives an answer: while all tests run at once on a busy
  /// machine, one can wait for its turn longer than that.
  private let network = WebNetwork(protocols: [InventedWeb.self], timeLimit: 600)

  @Test(arguments: ["www.nwaev.de", "nwaev.de", "WWW.NWAEV.DE", "raw.githubusercontent.com"])
  func itLoadsFromTheClubsWebsiteAndGitHubsRawAddress(host: String) async throws {
    let address = address(on: host)
    InventedWeb.answer(address, with: .data(Data("answer".utf8)))

    #expect(try await network.data(from: address) == Data("answer".utf8))
  }

  @Test(arguments: [
    "https://www.example.com", "https://github.com", "https://nwaev.de.example.com",
    "https://examplenwaev.de", "https://login.nwaev.de", "https://www.nwaev.de@example.com",
    "http://www.nwaev.de", "ftp://www.nwaev.de", "file:///etc/hosts", "www.nwaev.de",
  ])
  func itRefusesEveryOtherHostAndEveryOtherWay(address: String) async throws {
    let address = try #require(URL(string: address)).appending(path: UUID().uuidString)
    InventedWeb.answer(address, with: .data(Data("answer".utf8)))

    await #expect(throws: WebNetwork.RefusedAddress.self) { try await network.data(from: address) }
    #expect(InventedWeb.requests(for: address).isEmpty)
  }

  @Test func itFollowsARedirectToAHostItLoadsFrom() async throws {
    let (address, target) = (address(on: "nwaev.de"), address(on: "www.nwaev.de"))
    InventedWeb.answer(address, with: .redirect(to: target))
    InventedWeb.answer(target, with: .data(Data("answer".utf8)))

    #expect(try await network.data(from: address) == Data("answer".utf8))
  }

  @Test(arguments: ["https://www.example.com", "http://www.nwaev.de"])
  func itFollowsNoRedirectToAnotherOne(target: String) async throws {
    let address = address()
    let target = try #require(URL(string: target)).appending(path: UUID().uuidString)
    InventedWeb.answer(address, with: .redirect(to: target))
    InventedWeb.answer(target, with: .data(Data("answer".utf8)))

    await #expect(throws: UnusableAnswer.status(302)) {
      try await network.data(from: address)
    }
    #expect(InventedWeb.requests(for: target).isEmpty)
  }

  @Test func itNeitherSendsNorKeepsCookies() async throws {
    let address = address()
    InventedWeb.answer(
      address, with: .data(Data(), headers: ["Set-Cookie": "PHPSESSID=invented; path=/"]))

    _ = try await network.data(from: address)
    _ = try await network.data(from: address)

    let requests = InventedWeb.requests(for: address)
    #expect(requests.count == 2)
    #expect(requests.allSatisfy { !$0.httpShouldHandleCookies })
    #expect(requests.allSatisfy { $0.value(forHTTPHeaderField: "Cookie") == nil })
    #expect(HTTPCookieStorage.shared.cookies(for: address)?.isEmpty ?? true)
  }

  /// A pull asks the website, and shows no answer from before.
  @Test func itAsksAnewEachTime() async throws {
    let address = address()
    InventedWeb.answer(address, with: .data(Data("old".utf8)))
    _ = try await network.data(from: address)
    InventedWeb.answer(address, with: .data(Data("new".utf8)))

    #expect(try await network.data(from: address) == Data("new".utf8))
  }

  @Test(arguments: [404, 500, 304])
  func anAnswerOtherThanTheContentIsAnError(status: Int) async throws {
    let address = address()
    InventedWeb.answer(address, with: .data(Data("sorry".utf8), status: status))

    await #expect(throws: UnusableAnswer.status(status)) {
      try await network.data(from: address)
    }
  }

  @Test func anAnswerOfFiveMegabytesIsTheLargest() async throws {
    let (largest, tooLarge) = (address(), address())
    InventedWeb.answer(largest, with: .data(Data(count: 5_000_000)))
    InventedWeb.answer(tooLarge, with: .data(Data(count: 5_000_001)))

    #expect(try await network.data(from: largest).count == 5_000_000)
    await #expect(throws: UnusableAnswer.size) { try await network.data(from: tooLarge) }
  }

  /// It does not wait for the end of an answer that announces its size.
  @Test func anAnswerThatAnnouncesTooMuchIsNotLoaded() async throws {
    let address = address()
    InventedWeb.answer(
      address, with: .data(Data("start".utf8), headers: ["Content-Length": "5000001"]))

    await #expect(throws: UnusableAnswer.size) { try await network.data(from: address) }
  }

  @Test(arguments: [nil, Data("start".utf8)])
  func anAnswerThatTakesTooLongIsAnError(start: Data?) async throws {
    let network = WebNetwork(protocols: [InventedWeb.self], timeLimit: 0.2)
    let address = address()
    InventedWeb.answer(address, with: .endless(start))

    let error = await #expect(throws: URLError.self) { try await network.data(from: address) }
    #expect(error?.code == .timedOut)
  }

  @Test func withoutAConnectionThereIsAnError() async {
    await #expect(throws: URLError.self) { try await network.data(from: address()) }
  }

  /// An address that no other test has.
  private func address(on host: String = "www.nwaev.de") -> URL {
    URL(string: "https://\(host)/\(UUID().uuidString)")!
  }
}
