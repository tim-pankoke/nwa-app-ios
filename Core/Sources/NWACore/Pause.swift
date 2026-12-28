import Foundation

/// How long the app leaves a host alone once it has answered.
struct Pause {
  let seconds: TimeInterval

  /// Whether it is over at the moment. It is where no answer is known, and where the
  /// last one lies in the future, since the clock was set back then.
  func isOver(at moment: Date, since lastAnswer: Date?) -> Bool {
    guard let lastAnswer else { return true }
    return !(0..<seconds).contains(moment.timeIntervalSince(lastAnswer))
  }
}
