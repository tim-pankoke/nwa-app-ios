import Foundation

/// What the app starts with: its seams, and the document of the Rule book.
public struct Launch: Sendable {
  public let seams: Seams
  /// The document to use in place of the one that ships with the app.
  private let documentData: Data?
  /// Whether it goes without the Notice on the app, as if the User had confirmed it.
  let isAppNoticeConfirmed: Bool

  public init(seams: Seams, documentData: Data? = nil, isAppNoticeConfirmed: Bool = false) {
    self.seams = seams
    self.documentData = documentData
    self.isAppNoticeConfirmed = isAppNoticeConfirmed
  }

  /// The app's own launch: the real clock and storage, the network given, and
  /// the Rule book that ships with the app. In a debug build, the arguments of
  /// the process replace each of them, and confirm the Notice on the app
  /// (`LaunchArguments`).
  public init(arguments: [String], network: any Network) {
    let own = Seams(now: { .now }, network: network, storage: .applicationSupportDirectory)
    #if DEBUG
      let replacements = LaunchArguments(arguments)
      self.init(
        seams: replacements.seams(in: own), documentData: replacements.ruleBook,
        isAppNoticeConfirmed: replacements.isAppNoticeConfirmed)
    #else
      self.init(seams: own)
    #endif
  }

  /// Reads the document the app starts with.
  public func document() throws(RuleBookDocumentError) -> RuleBookDocument {
    if let documentData { return try RuleBookDocument(data: documentData) }
    return try RuleBookDocument(data: RuleBookDocument.shippedData())
  }
}

#if DEBUG
  /// The launch arguments by which a UI test replaces the app's seams and its
  /// Rule book, and confirms the Notice on the app. They exist in debug builds only.
  /// One without its value stops the app, so that no test runs on what it meant to
  /// replace.
  private struct LaunchArguments {
    private let arguments: [String]

    init(_ arguments: [String]) { self.arguments = arguments }

    /// `--now <moment>` stops the clock at a moment such as
    /// `2027-07-01T12:00:00+02:00`, `--without-network` lets the app reach
    /// nothing, `--answers <JSON>` lets it reach only the addresses in an object
    /// that has the answer of each in Base64, and `--empty-storage` gives it a
    /// new folder to store in.
    func seams(in own: Seams) -> Seams {
      let ownFolder = arguments.contains("--empty-storage")
      return Seams(
        now: now.map { moment in { @Sendable in moment } } ?? own.now,
        network: network ?? own.network,
        storage: ownFolder ? .temporaryDirectory.appending(path: UUID().uuidString) : own.storage)
    }

    private var now: Date? {
      guard let value = value(of: "--now") else { return nil }
      guard let moment = try? Date(value, strategy: .iso8601) else {
        fatalError("--now needs a moment such as 2027-07-01T12:00:00+02:00, not \(value)")
      }
      return moment
    }

    private var network: (any Network)? {
      if let value = value(of: "--answers") {
        guard let answers = try? JSONDecoder().decode([String: Data].self, from: Data(value.utf8))
        else { fatalError("--answers needs an object with an answer in Base64 per address") }
        return GivenAnswers(answers: answers)
      }
      return arguments.contains("--without-network") ? NoNetwork() : nil
    }

    /// `--rule-book <JSON>` gives the document in place of the shipped one.
    var ruleBook: Data? { value(of: "--rule-book").map { Data($0.utf8) } }

    /// `--app-notice-confirmed` opens the app on the map, as at each launch but the first.
    var isAppNoticeConfirmed: Bool { arguments.contains("--app-notice-confirmed") }

    private func value(of name: String) -> String? {
      guard let index = arguments.firstIndex(of: name) else { return nil }
      guard index + 1 < arguments.count else { fatalError("\(name) needs a value") }
      return arguments[index + 1]
    }
  }

  /// A network that reaches only the addresses it has an answer for.
  private struct GivenAnswers: Network {
    let answers: [String: Data]

    func content(at address: URL, unlessTagged tag: String?) async throws -> WebContent? {
      guard let answer = answers[address.absoluteString] else { throw NoNetwork.Unreachable() }
      return WebContent(data: answer, tag: nil)
    }
  }
#endif
