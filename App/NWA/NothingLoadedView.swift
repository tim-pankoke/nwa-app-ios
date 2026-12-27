import SwiftUI

/// What the tab of the news says in the place of what did not load, with a button
/// for another try.
struct NothingLoadedView: View {
  let title: String
  let text: String
  let tryAgain: () async -> Void

  var body: some View {
    ContentUnavailableView {
      Label(title, systemImage: "newspaper")
    } description: {
      Text(text)
    } actions: {
      Button("Erneut versuchen") { Task { await tryAgain() } }
        .buttonStyle(.borderedProminent)
    }
  }
}
