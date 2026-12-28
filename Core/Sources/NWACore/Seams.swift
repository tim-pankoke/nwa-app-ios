import Foundation

/// What the app takes from outside itself, and the only things that a test
/// replaces: the clock, the network and the folder it stores in. The User's location
/// is not among them, since only the system's map knows it (`UsersLocation`).
public struct Seams: Sendable {
  /// The clock: the moment it is.
  public let now: @Sendable () -> Date
  public let network: any Network
  /// The folder the app stores in. It exists only once something is stored.
  public let storage: URL

  public init(now: @escaping @Sendable () -> Date, network: any Network, storage: URL) {
    self.now = now
    self.network = network
    self.storage = storage
  }
}

/// The app's way to the hosts it loads from. Apple's map and the web pages in
/// Safari's view load on their own.
public protocol Network: Sendable {
  /// The content at the address, or none where it still is the one with that tag. It
  /// throws an `UnusableAnswer` where the host has answered without it, and another
  /// error where no answer came.
  func content(at address: URL, unlessTagged tag: String?) async throws -> WebContent?
}

extension Network {
  /// The content at the address, whatever it was before. It throws the same errors.
  public func data(from address: URL) async throws -> Data {
    guard let content = try await content(at: address, unlessTagged: nil) else {
      throw UnusableAnswer.status(304)
    }
    return content.data
  }
}

/// What a host has at an address.
public struct WebContent: Codable, Equatable, Sendable {
  public let data: Data
  /// What the host tells this content from an earlier or a later one by, its `ETag`,
  /// where it names one.
  public let tag: String?

  public init(data: Data, tag: String?) {
    self.data = data
    self.tag = tag
  }
}

/// Why the answer of a host is not the content of the address.
public enum UnusableAnswer: Error, Equatable {
  /// It has another HTTP status than 200. It is that of the redirect where one
  /// leads to an address the app does not load.
  case status(Int)
  /// It is larger than the app loads.
  case size
}

/// A network that reaches nothing, as at a Water without reception.
public struct NoNetwork: Network {
  public struct Unreachable: Error {}

  public init() {}

  public func content(at address: URL, unlessTagged tag: String?) async throws -> WebContent? {
    throw Unreachable()
  }
}
