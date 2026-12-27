import Foundation

/// The adapter for the network: loads from the club's website and from GitHub's
/// raw address, over HTTPS alone, without cookies, and keeps nothing itself.
public struct WebNetwork: Network {
  /// The address has another host than the two, or no HTTPS, so it is not asked.
  /// Where the connection fails or takes too long, there is a `URLError` instead.
  public struct RefusedAddress: Error {}

  private static let hosts: Set = ["nwaev.de", "www.nwaev.de", "raw.githubusercontent.com"]

  /// The most bytes an answer may have. The largest one the app asks for is the
  /// document of the Rule book, below 1 MB.
  private static let sizeLimit = 5_000_000

  private let session: URLSession

  public init() { self.init(protocols: []) }

  /// A test brings the protocol that answers in the place of the web. The time
  /// limit, in seconds, is for the whole of an answer.
  package init(protocols: [URLProtocol.Type], timeLimit: TimeInterval = 30) {
    let configuration = URLSessionConfiguration.ephemeral
    configuration.httpCookieStorage = nil
    configuration.httpShouldSetCookies = false
    configuration.httpCookieAcceptPolicy = .never
    configuration.urlCredentialStorage = nil
    configuration.urlCache = nil
    configuration.timeoutIntervalForResource = timeLimit
    // Else a wait of 60 seconds within an answer ends it before a longer limit does.
    configuration.timeoutIntervalForRequest = timeLimit
    configuration.protocolClasses = protocols + (configuration.protocolClasses ?? [])
    session = URLSession(configuration: configuration)
  }

  // Off the caller's actor: reading byte by byte on the main one takes seconds.
  @concurrent public func content(
    at address: URL, unlessTagged tag: String?
  ) async throws -> WebContent? {
    guard Self.loads(address) else { throw RefusedAddress() }
    var request = URLRequest(url: address)
    request.httpShouldHandleCookies = false
    request.setValue(tag, forHTTPHeaderField: "If-None-Match")
    let (bytes, response) = try await session.bytes(for: request, delegate: RedirectGuard())
    // Ends the load where the answer is dropped before its end.
    defer { bytes.task.cancel() }
    let answer = response as? HTTPURLResponse
    if let status = answer?.statusCode, status != 200 {
      if status == 304, tag != nil { return nil }
      throw UnusableAnswer.status(status)
    }
    guard response.expectedContentLength <= Self.sizeLimit else { throw UnusableAnswer.size }
    var data = Data()
    for try await byte in bytes {
      guard data.count < Self.sizeLimit else { throw UnusableAnswer.size }
      data.append(byte)
    }
    return WebContent(data: data, tag: answer?.value(forHTTPHeaderField: "ETag"))
  }

  private static func loads(_ address: URL) -> Bool {
    guard address.scheme?.lowercased() == "https", let host = address.host() else { return false }
    return hosts.contains(host.lowercased())
  }

  /// Follows a redirect only to an address the adapter loads from.
  private final class RedirectGuard: NSObject, URLSessionTaskDelegate {
    func urlSession(
      _ session: URLSession, task: URLSessionTask,
      willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest
    ) async -> URLRequest? {
      request.url.map(WebNetwork.loads) == true ? request : nil
    }
  }
}
