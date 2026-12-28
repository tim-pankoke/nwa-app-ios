import SwiftUI

/// The button that closes the sheet or the full screen it is in.
struct CloseButton: View {
  @Environment(\.dismiss) private var dismiss

  var body: some View {
    Button("Schließen", systemImage: "xmark", role: .close) { dismiss() }
  }
}
