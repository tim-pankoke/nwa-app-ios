import Foundation

/// The document that holds the Rule books of one or more Seasons. It is part of
/// the app, and an installed app downloads later versions from this repo
/// (ADR 0003).
public struct RuleBookDocument: Equatable, Sendable {
  /// The one format this app reads. The document names it, and so does the
  /// name of its file: an incompatible format gets a file of its own.
  public static let format = 1

  /// The name of its file in the package's resources. That path in the repo is
  /// part of its `address`, so the file never moves.
  public static let fileName = "rule-book.v\(format).json"

  /// Where the app asks for its latest version: the file on `main` in this repo, at
  /// GitHub's raw address. Every installed app asks there, so it never changes.
  public static let address = URL(
    string: "https://raw.githubusercontent.com/tim-pankoke/nwa-app-ios/main/"
      + "Core/Sources/NWACore/Resources/\(fileName)")!

  /// Tells a later document from an older one: each change of the document
  /// raises it to one above the version on `main`.
  public let version: Int
  public let ruleBooks: [RuleBook]
  /// The Lines of the rivers, for every Season.
  public let lines: [Line]
  /// Whom the app has to name where it shows them, or none without Lines. They
  /// are a part of the document of their own, with a licence of their own.
  public let creditOfLines: String?

  /// Reads a document. One it cannot read is a `RuleBookDocumentError`.
  public init(data: Data) throws(RuleBookDocumentError) {
    do {
      let format = try JSONDecoder().decode(Header.self, from: data).format
      guard format == Self.format else { throw RuleBookDocumentError.unknownFormat(format) }
      let content = try JSONDecoder().decode(Content.self, from: data)
      version = content.version
      ruleBooks = content.ruleBooks
      lines = content.openStreetMap?.lines ?? []
      creditOfLines = content.openStreetMap?.credit
    } catch let error as RuleBookDocumentError {
      throw error
    } catch {
      throw .broken(String(describing: error))
    }
  }

  /// The Rule book of the Season the moment lies in, or the newest one where that
  /// year has none: the Waters stay, but their Rules don't count then.
  func ruleBook(on moment: Date) -> RuleBook? {
    let year = Day(of: moment).year
    return ruleBooks.first { $0.season == year } ?? newestRuleBook
  }

  /// The one of the latest Season.
  var newestRuleBook: RuleBook? { ruleBooks.max { $0.season < $1.season } }

  func hasRuleBook(for year: Int) -> Bool { ruleBooks.contains { $0.season == year } }

  /// The Lines of a Water, in the document's order.
  func lines(of water: Water) -> [Line] { lines.filter { $0.water == water.number } }

  /// The document that ships with the app, as it lies in the repo.
  public static func shippedData() throws(RuleBookDocumentError) -> Data {
    guard let file = Bundle.module.url(forResource: fileName, withExtension: nil),
      let data = try? Data(contentsOf: file)
    else { throw .broken("\(fileName) is not in the app") }
    return data
  }

  /// What a document of every format has.
  private struct Header: Decodable {
    let format: Int
  }

  private struct Content: Decodable {
    let version: Int
    let ruleBooks: [RuleBook]
    let openStreetMap: OpenStreetMapPart?
  }

  /// What comes from OpenStreetMap, apart from the Rule books, since it has a
  /// licence of its own.
  private struct OpenStreetMapPart: Decodable {
    let credit: String
    let lines: [Line]
  }
}

/// Why the app cannot read a document.
public enum RuleBookDocumentError: Error, Equatable {
  /// It is no document of the format it names, with what is wrong in it.
  case broken(String)
  /// It names a format that this app does not know.
  case unknownFormat(Int)
}
