import Foundation

/// The newest document the app has: the one it ships with, or the last download of the
/// one on `main` in this repo (ADR 0003).
actor LatestDocument {
  /// What the app keeps, in one file, so that its parts always belong together.
  private struct Kept: Codable {
    /// When the host last answered, be it without a document that counts.
    var lastAnswer: Date?
    /// The document in use, or none where that is the one the app ships with.
    var download: WebContent?
  }

  private static let keptName = "download.json"
  /// The app asks at most every six hours. A try without an answer does not count, so
  /// that it asks again as soon as it comes to the front the next time.
  private static let pause = Pause(seconds: 6 * 60 * 60)

  /// The document the app starts with, or none where it can read neither.
  nonisolated let atLaunch: RuleBookDocument?

  private let seams: Seams
  private let files: KeptFiles
  private var kept: Kept
  /// The version of the document in use, or none where there is none.
  private var version: Int?

  init(launch: Launch) {
    seams = launch.seams
    files = KeptFiles(folder: "rule-book", in: launch.seams.storage)
    var kept =
      files.read(Self.keptName).flatMap { try? JSONDecoder().decode(Kept.self, from: $0) }
      ?? Kept()
    let shipped = try? launch.document()
    let download = kept.download.flatMap {
      Self.document(in: $0, inPlaceOf: shipped?.version)
    }
    if download == nil { kept.download = nil }
    self.kept = kept
    atLaunch = download ?? shipped
    version = atLaunch?.version
  }

  /// Asks for the document on `main`, where the last answer is old enough, and uses it
  /// from now on. It is none where the app stays with the one it has.
  func download() async -> RuleBookDocument? {
    guard Self.pause.isOver(at: seams.now(), since: kept.lastAnswer) else { return nil }
    let content: WebContent?
    do {
      content = try await seams.network.content(
        at: RuleBookDocument.address, unlessTagged: kept.download?.tag)
    } catch is UnusableAnswer {
      content = nil
    } catch {
      return nil
    }
    let document = content.flatMap { Self.document(in: $0, inPlaceOf: version) }
    if let document {
      version = document.version
      kept.download = content
    }
    kept.lastAnswer = seams.now()
    try? files.write(JSONEncoder().encode(kept), as: Self.keptName)
    return document
  }

  /// The document in a download, or none where it does not count: it cannot be read, has
  /// a fault, or is older than the version the app has otherwise.
  private static func document(
    in download: WebContent, inPlaceOf version: Int?
  ) -> RuleBookDocument? {
    guard let document = RuleBookValidation.validDocument(in: download.data),
      document.version >= version ?? .min
    else { return nil }
    return document
  }
}
