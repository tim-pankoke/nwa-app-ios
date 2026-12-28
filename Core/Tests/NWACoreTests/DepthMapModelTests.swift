import CoreGraphics
import Foundation
import NWACore
import Synchronization
import Testing

@MainActor @Suite("The Depth map in the sheet of a lake")
struct DepthMapModelTests {
  private let network = InventedNetwork()
  private let storage = InventedStorage.folder()
  private let address = URL(
    string: "https://www.nwaev.de/00/script_bild.php?schub=42&bild=muster.jpg")!

  @Test func itLoadsFromTheClubsWebsiteOnceItsLakeOpens() async throws {
    network.answer(address, with: InventedPicture.data(width: 80, height: 70))
    let depthMap = try depthMapOfTheOpenLake()
    #expect(depthMap.content == .loading)
    #expect(network.asked == [])

    await depthMap.open()

    #expect(try size(of: depthMap) == [80, 70])
    #expect(network.asked == [address])
  }

  @Test func withoutTheNetworkItSaysSoUntilATryWorks() async throws {
    let depthMap = try depthMapOfTheOpenLake()

    await depthMap.open()
    #expect(depthMap.content == Self.nothing)

    network.answer(address, with: InventedPicture.data(width: 80, height: 70))
    network.duringTheNextLoad { #expect(depthMap.content == .loading) }
    await depthMap.open()
    #expect(try size(of: depthMap) == [80, 70])
  }

  @Test func oneLoadedBeforeIsThereWithoutTheNetwork() async throws {
    network.answer(address, with: InventedPicture.data(width: 80, height: 70))
    let depthMap = try depthMapOfTheOpenLake()
    await depthMap.open()
    network.answer(address, with: nil)

    // Also where the view appears again, and once the app has started anew.
    await depthMap.open()
    #expect(try size(of: depthMap) == [80, 70])
    let later = try depthMapOfTheOpenLake()
    await later.open()
    #expect(try size(of: later) == [80, 70])
    #expect(network.asked == [address])
  }

  /// The sheet loads it anew where the file of the kept one is damaged.
  @Test func aKeptOneThatIsNoPictureLoadsAgain() async throws {
    network.answer(address, with: InventedPicture.data(width: 80, height: 70))
    await (try depthMapOfTheOpenLake()).open()
    #expect(!InventedStorage.files(in: storage).isEmpty)
    try InventedStorage.replaceFiles(in: storage) { $0.prefix(20) }

    let depthMap = try depthMapOfTheOpenLake()
    await depthMap.open()

    #expect(try size(of: depthMap) == [80, 70])
  }

  @Test(
    "an answer that is no picture counts as a failure, and is not kept",
    arguments: [
      .success(Data()), .success(Data("<html>Wartungsarbeiten</html>".utf8)),
      .success(InventedPicture.data(type: .pdf)), .success(InventedPicture.data().prefix(20)),
      .failure(.status(404)), .failure(.size),
    ] as [Result<Data, UnusableAnswer>])
  func anAnswerWithoutAPictureIsAFailure(answer: Result<Data, UnusableAnswer>) async throws {
    network.answer(address, with: answer)
    let depthMap = try depthMapOfTheOpenLake()

    await depthMap.open()

    #expect(depthMap.content == Self.nothing)
    #expect(InventedStorage.files(in: storage).isEmpty)
  }

  /// SwiftUI cancels the task of a view that leaves the screen.
  @Test func itIsKeptAlsoWhereItsLakeIsClosedWhileItLoads() async throws {
    let picture = InventedPicture.data(width: 80, height: 70)
    network.answer(address, with: picture)
    let depthMap = try depthMapOfTheOpenLake()
    let opening = Mutex<Task<Void, Never>?>(nil)
    network.duringTheNextLoad {
      opening.withLock { $0 }?.cancel()
      try? await Task.sleep(for: .milliseconds(1))
      #expect(!Task.isCancelled)
    }

    let task = Task { await depthMap.open() }
    opening.withLock { $0 = task }
    await task.value

    #expect(InventedStorage.files(in: storage) == [picture])
  }

  /// The club's have up to 1812 pixels. The limit leaves room for more, and keeps one
  /// from filling the phone's memory.
  @Test(arguments: [
    (800, 2400, [800, 2400]), (2400, 800, [2400, 800]), (2401, 2401, [2400, 2400]),
  ])
  func itHas2400PixelsAtMostOnEachSide(width: Int, height: Int, shown: [Int]) async throws {
    network.answer(address, with: InventedPicture.data(width: width, height: height))
    let depthMap = try depthMapOfTheOpenLake()

    await depthMap.open()

    #expect(try size(of: depthMap) == shown)
  }

  /// As on a phone without room: here a file is in the place of the folder.
  @Test func whereItCannotBeKeptItShowsAllTheSame() async throws {
    try Data().write(to: storage)
    network.answer(address, with: InventedPicture.data(width: 80, height: 70))
    let depthMap = try depthMapOfTheOpenLake()

    await depthMap.open()

    #expect(try size(of: depthMap) == [80, 70])
  }

  private static let nothing = DepthMapModel.Content.nothing(
    title: "Tiefenkarte nicht geladen",
    text: """
      Um eine Tiefenkarte zum ersten Mal zu zeigen, braucht die App das Internet. Prüfe die \
      Verbindung, und versuche es noch einmal.
      """)

  /// Opens the lake in an app that has just started, as its sheet does.
  private func depthMapOfTheOpenLake() throws -> DepthMapModel {
    let lake = InventedRuleBook.water(505, depthMap: address.absoluteString)
    let map = MapModel(
      launch: Launch(
        seams: Seams(now: { .now }, network: network, storage: storage),
        documentData: try InventedRuleBook.document(seasons: [2027: [lake]])))
    map.open(505)
    return map.depthMapModel(for: try #require(map.openSheet?.depthMap))
  }

  /// The width and the height of the picture that shows.
  private func size(of depthMap: DepthMapModel) throws -> [Int] {
    guard case .picture(let picture) = depthMap.content else { return [] }
    return [picture.width, picture.height]
  }
}
