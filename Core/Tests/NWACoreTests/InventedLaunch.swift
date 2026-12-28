import Foundation
import NWACore
import Synchronization

extension Launch {
  /// A launch without a network, on the document and the clock given, and with a storage
  /// of its own unless told else.
  static func invented(
    with document: Data, now: @escaping @Sendable () -> Date,
    storage: URL = InventedStorage.folder()
  ) -> Launch {
    Launch(
      seams: Seams(now: now, network: NoNetwork(), storage: storage), documentData: document)
  }
}

/// A clock that a test sets, and that each look at it moves on by a step. It stands still
/// in between, until the test lets it run.
final class Clock: Sendable {
  private let moment: Mutex<Date>
  private let step: TimeInterval
  /// When it began to run, by the real clock.
  private let start = Mutex<Date?>(nil)

  init(_ moment: Date, step: TimeInterval = 0) {
    self.moment = Mutex(moment)
    self.step = step
  }

  var now: Date {
    get {
      let runningTime = start.withLock { $0 }.map { Date.now.timeIntervalSince($0) } ?? 0
      return moment.withLock { moment in
        defer { moment += step }
        return moment + runningTime
      }
    }
    set { moment.withLock { $0 = newValue } }
  }

  /// Lets it run on from its moment, as the real one does.
  func run() { start.withLock { $0 = .now } }
}
