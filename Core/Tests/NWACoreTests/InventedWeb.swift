import Foundation
import Synchronization

/// A web that answers a `URLSession` in the place of the real one, and notes
/// what it was asked. Tests run at the same time, so each has addresses of its
/// own.
///
/// `URLProtocol` is `@unchecked Sendable`, which a subclass has to repeat. This
/// one is safe: it has no state but `web`, behind its lock.
final class InventedWeb: URLProtocol, @unchecked Sendable {
  enum Answer {
    case data(Data, status: Int = 200, headers: [String: String] = [:])
    case redirect(to: URL)
    /// An answer that begins with these bytes and never ends, or never begins.
    case endless(Data?)
  }

  private struct Web {
    var answers: [URL: Answer] = [:]
    var requests: [URLRequest] = []
  }

  private static let web = Mutex(Web())

  static func answer(_ address: URL, with answer: Answer) {
    web.withLock { $0.answers[address] = answer }
  }

  static func requests(for address: URL) -> [URLRequest] {
    web.withLock { web in web.requests.filter { $0.url == address } }
  }

  override class func canInit(with request: URLRequest) -> Bool { true }
  override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
  override func stopLoading() {}

  override func startLoading() {
    guard let address = request.url else { return }
    let answer = Self.web.withLock { web in
      web.requests.append(request)
      return web.answers[address]
    }
    switch answer {
    case .data(let data, let status, let headers):
      respond(from: address, status: status, headers: headers)
      client?.urlProtocol(self, didLoad: data)
      client?.urlProtocolDidFinishLoading(self)
    case .redirect(let target):
      let headers = ["Location": target.absoluteString]
      client?.urlProtocol(
        self, wasRedirectedTo: URLRequest(url: target),
        redirectResponse: response(from: address, status: 302, headers: headers))
      // What the session gets where it does not follow.
      respond(from: address, status: 302, headers: headers)
      client?.urlProtocolDidFinishLoading(self)
    case .endless(let start):
      guard let start else { return }
      respond(from: address, status: 200, headers: [:])
      client?.urlProtocol(self, didLoad: start)
    case nil:
      client?.urlProtocol(self, didFailWithError: URLError(.cannotConnectToHost))
    }
  }

  private func respond(from address: URL, status: Int, headers: [String: String]) {
    client?.urlProtocol(
      self, didReceive: response(from: address, status: status, headers: headers),
      cacheStoragePolicy: .allowed)
  }

  private func response(from address: URL, status: Int, headers: [String: String])
    -> HTTPURLResponse
  {
    HTTPURLResponse(url: address, statusCode: status, httpVersion: nil, headerFields: headers)!
  }
}
