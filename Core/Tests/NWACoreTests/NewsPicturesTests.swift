import CoreGraphics
import Foundation
import NWACore
import Testing
import UniformTypeIdentifiers

@MainActor @Suite("The pictures of the News items")
struct NewsPicturesTests {
  private let network = InventedNetwork()
  private let storage = URL.temporaryDirectory.appending(path: "Storage \(UUID().uuidString)")

  @Test func aPictureLoadsFromTheClubsWebsite() async throws {
    let news = await news(with: ["steg"])
    network.answer(address(of: "steg"), with: InventedPicture.data(width: 40, height: 30))

    let picture = try #require(await picture(0, of: news))

    #expect(picture.width == 40)
    #expect(picture.height == 30)
  }

  @Test func aPictureLoadedBeforeIsThereWithoutTheNetwork() async {
    let news = await news(with: ["steg"])
    network.answer(address(of: "steg"), with: InventedPicture.data())
    #expect(await picture(0, of: news) != nil)
    network.answer(address(of: "steg"), with: nil)

    #expect(await picture(0, of: news) != nil)
    #expect(await picture(0, of: self.news()) != nil)
    #expect(network.asked.count { $0 == address(of: "steg") } == 1)
  }

  @Test func anItemWithoutAPictureAsksForNone() async {
    let news = await news(with: [nil])
    let asked = network.asked

    #expect(await picture(0, of: news) == nil)
    #expect(network.asked == asked)
  }

  @Test(arguments: [
    nil, Data(), Data("<html><script>alert(1)</script></html>".utf8),
    Data(#"<svg xmlns="http://www.w3.org/2000/svg" width="9" height="9"/>"#.utf8),
    InventedPicture.data(type: .tiff), InventedPicture.data(type: .pdf),
    InventedPicture.data().prefix(20),
  ])
  func withoutAnAnswerThatIsAPictureThereIsNoneUntilTheNextTry(answer: Data?) async {
    let news = await news(with: ["steg"])
    network.answer(address(of: "steg"), with: answer)
    #expect(await picture(0, of: news) == nil)
    network.answer(address(of: "steg"), with: InventedPicture.data())

    #expect(await picture(0, of: news) != nil)
  }

  /// The rows ask again for a picture that is not there once the round changes. It
  /// does so with a list of the same minute and of the same items too.
  @Test func eachListThatLoadsBeginsANewRoundForThePictures() async {
    let news = news()
    var rounds = [news.pictureRound]
    for answer in [page(with: ["steg"]), page(with: ["steg"]), InventedNewsPage.page()] {
      network.answer(list, with: answer)
      await news.refresh()
      rounds.append(news.pictureRound)
    }

    #expect(rounds == [0, 1, 2, 2])
  }

  @Test(arguments: [UTType.jpeg, .png, .gif])
  func itReadsTheKindsOfPicturesOfTheWeb(type: UTType) async {
    let news = await news(with: ["steg"])
    network.answer(address(of: "steg"), with: InventedPicture.data(type: type))

    #expect(await picture(0, of: news) != nil)
  }

  /// The longest side has 600 pixels at most: a list of 30 pictures is in memory.
  @Test(arguments: [(600, 300, 600, 300), (601, 300, 600, 300), (1000, 2000, 300, 600)])
  func aLargePictureIsMadeSmaller(width: Int, height: Int, shownWidth: Int, shownHeight: Int)
    async throws
  {
    let news = await news(with: ["steg"])
    network.answer(address(of: "steg"), with: InventedPicture.data(width: width, height: height))

    let picture = try #require(await picture(0, of: news))

    #expect(abs(picture.width - shownWidth) <= 1)
    #expect(abs(picture.height - shownHeight) <= 1)
    #expect(max(picture.width, picture.height) == max(shownWidth, shownHeight))
  }

  /// A small file can hold a picture that fills the phone's memory.
  @Test func aPictureOfMoreThan50MegapixelsIsNone() async {
    let news = await news(with: ["largest", "too-large"])
    network.answer(
      address(of: "largest"), with: InventedPicture.data(width: 10_000, height: 5_000))
    network.answer(
      address(of: "too-large"), with: InventedPicture.data(width: 10_000, height: 5_001))

    #expect(await picture(0, of: news) != nil)
    #expect(await picture(1, of: news) == nil)
  }

  @Test func whatLeavesTheListIsDeleted() async {
    let (stays, leaves) = (InventedPicture.data(shade: 0.2), InventedPicture.data(shade: 0.8))
    let news = await news(with: ["stays", "leaves"])
    network.answer(address(of: "stays"), with: stays)
    network.answer(address(of: "leaves"), with: leaves)
    for index in 0...1 { #expect(await picture(index, of: news) != nil) }
    #expect(keptFiles().contains(leaves))

    network.answer(list, with: page(with: ["new", "stays"]))
    await news.refresh()

    let kept = keptFiles()
    #expect(kept.contains(stays))
    #expect(!kept.contains(leaves))
    #expect(!kept.contains { $0.contains(Data("leaves".utf8)) })
  }

  @Test func aListThatDoesNotLoadDeletesNothing() async {
    let picture = InventedPicture.data()
    let news = await news(with: ["steg"])
    network.answer(address(of: "steg"), with: picture)
    #expect(await self.picture(0, of: news) != nil)
    network.answer(list, with: InventedNewsPage.page())

    await news.refresh()

    #expect(keptFiles().contains(picture))
  }

  @Test func aPictureWhoseItemLeavesTheListWhileItLoadsIsNotKept() async {
    let picture = InventedPicture.data()
    let news = await news(with: ["leaves"])
    network.answer(address(of: "leaves"), with: picture)
    let (network, list, page) = (network, list, page(with: ["new"]))
    network.duringTheNextLoad {
      network.answer(list, with: page)
      await news.refresh()
    }

    #expect(await self.picture(0, of: news) != nil)

    #expect(!keptFiles().contains(picture))
  }

  private let list = URL(string: "https://www.nwaev.de/index.php?section=nachr")!

  private func address(of picture: String) -> URL {
    URL(string: "https://www.nwaev.de/" + InventedNewsPage.picture(picture))!
  }

  private func page(with pictures: [String?]) -> Data {
    InventedNewsPage.page(
      pictures.enumerated().map { index, picture in
        InventedNewsPage.row(id: index + 1, picture: picture.map(InventedNewsPage.picture))
      }.joined())
  }

  private func news() -> NewsModel {
    NewsModel(launch: Launch(seams: Seams(now: { .now }, network: network, storage: storage)))
  }

  /// The tab with one News item for each name of a picture, or for none.
  private func news(with pictures: [String?]) async -> NewsModel {
    network.answer(list, with: page(with: pictures))
    let news = news()
    await news.open()
    return news
  }

  /// The picture of the News item at that place in the list.
  private func picture(_ index: Int, of news: NewsModel) async -> CGImage? {
    guard case .items(let items, _, _) = news.content else { return nil }
    return await news.picture(of: items[index])
  }

  /// The content of every file in the storage.
  private func keptFiles() -> [Data] {
    let files = FileManager.default.enumerator(at: storage, includingPropertiesForKeys: nil)
    return (files?.allObjects as? [URL] ?? []).compactMap { try? Data(contentsOf: $0) }
  }
}
