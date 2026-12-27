import SwiftUI

/// A note in the sheet of a Water, such as where the sources disagree, or when its
/// Rules were last checked.
struct NoteView: View {
  let note: String

  var body: some View {
    Label(note, systemImage: "info.circle")
      .font(.subheadline)
      .foregroundStyle(.secondary)
  }
}
