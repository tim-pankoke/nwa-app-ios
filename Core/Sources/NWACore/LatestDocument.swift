import Foundation

/// The newest document the app has: the one it ships with, or the last download of the
/// one on `main` in this repo that counts (ADR 0003).
actor LatestDocument {
  /// What the app keeps, in one file, so that its parts always belong together.
  private struct Kept: Codable {
    /// When the host last answered, be it without a document that counts.
    var lastAnswer: Date?
    /// The content of the document in use, or none where that is the one the app ships
    /// with.
    var inUse: WebContent?
    /// What the host had last, where the app has dropped it.
    var dropped: Dropped?
  }

  /// Content that does not count. The app loads it again only once it has changed.
  private struct Dropped: Codable {
    let tag: String
    /// The version of the document that the app shipped with. Once it ships with another
    /// one, the tag no longer counts: an updated app may take what the one before dropped.
    let shippedVersion: Int?
  }

  private static let keptName = "download.json"
  /// The app asks at most every six hours. A try without a whole answer does not count,
  /// since there was no network or too little of it, so that the app asks again as soon
  /// as it comes to the front the next time.
  private static let pause = Pause(seconds: 6 * 60 * 60)

  /// The document the app starts with, or none where it can read neither.
  nonisolated let atLaunch: RuleBookDocument?

  private let seams: Seams
  private let files: KeptFiles
  private let shippedVersion: Int?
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
    let downloaded = kept.inUse.flatMap {
      Self.documentThatCounts(in: $0, notOlderThan: shipped?.version)
    }
    if downloaded == nil { kept.inUse = nil }
    if kept.dropped?.shippedVersion != shipped?.version { kept.dropped = nil }
    self.kept = kept
    shippedVersion = shipped?.version
    atLaunch = downloaded ?? shipped
    version = atLaunch?.version
  }

  /// Asks for the document on `main`, where the last answer is old enough, and uses it
  /// from now on. It is none where the app stays with the one it has.
  func download() async -> RuleBookDocument? {
    guard Self.pause.isOver(at: seams.now(), since: kept.lastAnswer) else { return nil }
    let content: WebContent?
    do {
      content = try await seams.network.content(
        at: RuleBookDocument.address, unlessTagged: kept.dropped?.tag ?? kept.inUse?.tag)
    } catch is UnusableAnswer {
      content = nil
    } catch {
      return nil
    }
    let document = content.flatMap { use($0) }
    kept.lastAnswer = seams.now()
    try? files.write(JSONEncoder().encode(kept), as: Self.keptName)
    return document
  }

  /// Uses the document in the content from now on, or drops the content where it has none
  /// that counts.
  private func use(_ content: WebContent) -> RuleBookDocument? {
    guard let document = Self.documentThatCounts(in: content, notOlderThan: version) else {
      kept.dropped = content.tag.map { Dropped(tag: $0, shippedVersion: shippedVersion) }
      return nil
    }
    version = document.version
    kept.inUse = content
    kept.dropped = nil
    return document
  }

  /// The document in the content, or none where it does not count: it cannot be read, has
  /// a fault, or is older than the version the app has otherwise.
  private static func documentThatCounts(
    in content: WebContent, notOlderThan version: Int?
  ) -> RuleBookDocument? {
    guard let document = RuleBookValidation.validDocument(in: content.data),
      document.version >= version ?? .min
    else { return nil }
    return document
  }
}
