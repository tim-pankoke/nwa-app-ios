import Foundation
import NWACore
import Synchronization

/// A network that has the answers a test gives it, reaches nothing else, and
/// notes what it was asked for.
final class InventedNetwork: Network {
  private struct State {
    var answers: [URL: Data] = [:]
    var asked: [URL] = []
    var underWay: (@MainActor @Sendable () async -> Void)?
  }

  private let state = Mutex(State())

  /// The addresses it was asked for, in their order.
  var asked: [URL] { state.withLock { $0.asked } }

  /// Answers the address from now on, or no longer reaches it.
  func answer(_ address: URL, with data: Data?) {
    state.withLock { $0.answers[address] = data }
  }

  /// Runs the action once, while the next load is under way.
  func duringTheNextLoad(_ action: @escaping @MainActor @Sendable () async -> Void) {
    state.withLock { $0.underWay = action }
  }

  func data(from address: URL) async throws -> Data {
    let underWay = state.withLock { state in
      state.asked.append(address)
      defer { state.underWay = nil }
      return state.underWay
    }
    await underWay?()
    guard let answer = state.withLock({ $0.answers[address] }) else {
      throw URLError(.notConnectedToInternet)
    }
    return answer
  }
}
