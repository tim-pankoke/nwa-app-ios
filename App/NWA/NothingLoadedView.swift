import SwiftUI

/// What the app says in the place of what did not load, with a button for another try.
struct NothingLoadedView: View {
  let title: String
  let text: String
  let systemImage: String
  let tryAgain: () async -> Void

  var body: some View {
    ContentUnavailableView {
      Label(title, systemImage: systemImage)
    } description: {
      Text(text)
    } actions: {
      Button("Erneut versuchen") { Task { await tryAgain() } }
        .buttonStyle(.borderedProminent)
    }
  }
}
