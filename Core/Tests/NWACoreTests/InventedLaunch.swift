import Foundation
import NWACore
import Synchronization

extension Launch {
  /// A launch without a network, on the document and the clock given.
  static func invented(with document: Data, now: @escaping @Sendable () -> Date) -> Launch {
    Launch(
      seams: Seams(now: now, network: NoNetwork(), storage: InventedStorage.folder()),
      documentData: document)
  }
}

/// A clock that a test sets, and that each look at it moves on by a step.
final class Clock: Sendable {
  private let moment: Mutex<Date>
  private let step: TimeInterval

  init(_ moment: Date, step: TimeInterval = 0) {
    self.moment = Mutex(moment)
    self.step = step
  }

  var now: Date {
    get {
      moment.withLock { moment in
        defer { moment += step }
        return moment
      }
    }
    set { moment.withLock { $0 = newValue } }
  }
}
