/// A load that is under way once at most. It goes on where a task that waits for it
/// is cancelled, as SwiftUI does with that of a view that leaves the screen.
@MainActor final class SingleLoad {
  private var task: Task<Void, Never>?

  /// Runs the load, or waits for the one under way.
  func run(_ load: @escaping @MainActor () async -> Void) async {
    if task == nil {
      task = Task {
        await load()
        task = nil
      }
    }
    await task?.value
  }
}
