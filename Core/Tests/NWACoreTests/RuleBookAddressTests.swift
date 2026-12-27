import Foundation
import NWACore
import Testing

/// The address of the document is a contract with every installed app (ADR 0003): it
/// never changes, and the document never moves away from it.
@Suite("The address of the document")
struct RuleBookAddressTests {
  /// Where the app asks for a document of each format there has been. An incompatible
  /// format adds a line, and none ever changes or goes: apps that are not updated still
  /// ask there.
  static let addresses = [
    1: "https://raw.githubusercontent.com/tim-pankoke/nwa-app-ios/main/"
      + "Core/Sources/NWACore/Resources/rule-book.v1.json"
  ]

  @Test func theAppAsksAtTheAddressOfItsFormat() {
    #expect(RuleBookDocument.address.absoluteString == Self.addresses[RuleBookDocument.format])
  }

  /// GitHub tells upper from lower case and follows no link, unlike the Mac. So this
  /// compares the path as it really is.
  @Test(arguments: addresses)
  func aDocumentOfEachFormatLiesAtItsAddress(format: Int, address: String) throws {
    let path = try path(at: address)
    let file = Self.repo.appending(path: path)

    let real = try file.resourceValues(forKeys: [.canonicalPathKey, .isRegularFileKey])
    #expect(real.isRegularFile == true)
    #expect(real.canonicalPath?.hasSuffix("/\(path)") == true)
    let document = try JSONSerialization.jsonObject(with: Data(contentsOf: file))
    #expect((document as? [String: Any])?["format"] as? Int == format)
  }

  @Test func theDocumentThatShipsWithTheAppIsTheOneAtTheAddress() throws {
    let file = Self.repo.appending(path: try path(at: RuleBookDocument.address.absoluteString))

    #expect(try Data(contentsOf: file) == RuleBookDocument.shippedData())
  }

  @Test func theDocsNameThePathAndThatItNeverMoves() throws {
    let docs = try String(
      contentsOf: Self.repo.appending(path: "CLAUDE.md"), encoding: .utf8)
    let paragraph = try #require(
      docs.split(separator: "\n").first { $0.contains("**The Rule book's document**") })

    #expect(paragraph.contains(try path(at: RuleBookDocument.address.absoluteString)))
    #expect(paragraph.contains("never moves"))
    #expect(paragraph.contains("an incompatible format gets an address of its own"))
  }

  /// The path in the repo that the address on `main` leads to.
  private func path(at address: String) throws -> String {
    let main = "https://raw.githubusercontent.com/tim-pankoke/nwa-app-ios/main/"
    try #require(address.hasPrefix(main))
    return String(address.dropFirst(main.count))
  }

  /// The folder of the repo, from Core/Tests/NWACoreTests in it.
  private static let repo = URL(filePath: #filePath).deletingLastPathComponent()
    .appending(path: "../../..").standardizedFileURL
}
