import Foundation
import NWACore
import Synchronization

/// A network that has the answers a test gives it, reaches nothing else, and
/// notes what it was asked for.
final class InventedNetwork: Network {
  private struct State {
    var answers: [URL: Result<WebContent, UnusableAnswer>] = [:]
    var asked: [URL] = []
    var loaded: [Data] = []
    var underWay: (@MainActor @Sendable () async -> Void)?
  }

  private let state = Mutex(State())

  /// The addresses it was asked for, in their order.
  var asked: [URL] { state.withLock { $0.asked } }

  /// The contents it has loaded, in their order.
  var loaded: [Data] { state.withLock { $0.loaded } }

  /// Answers the address from now on, or no longer reaches it. Content with a tag is not
  /// loaded again by one who has the tag.
  func answer(_ address: URL, with data: Data?, tag: String? = nil) {
    state.withLock {
      $0.answers[address] = data.map { .success(WebContent(data: $0, tag: tag)) }
    }
  }

  /// Answers the address from now on, with its content or without it.
  func answer(_ address: URL, with answer: Result<Data, UnusableAnswer>, tag: String? = nil) {
    state.withLock { $0.answers[address] = answer.map { WebContent(data: $0, tag: tag) } }
  }

  /// Runs the action once, while the next load is under way.
  func duringTheNextLoad(_ action: @escaping @MainActor @Sendable () async -> Void) {
    state.withLock { $0.underWay = action }
  }

  func content(at address: URL, unlessTagged tag: String?) async throws -> WebContent? {
    let underWay = state.withLock { state in
      state.asked.append(address)
      defer { state.underWay = nil }
      return state.underWay
    }
    await underWay?()
    guard let answer = state.withLock({ $0.answers[address] }) else {
      throw URLError(.notConnectedToInternet)
    }
    let content = try answer.get()
    if let tag, content.tag == tag { return nil }
    state.withLock { $0.loaded.append(content.data) }
    return content
  }
}
