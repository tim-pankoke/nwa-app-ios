import SwiftUI

/// A button in a line of its own, high enough for the finger.
struct LineButton: View {
  let title: String
  let systemImage: String
  let perform: () -> Void

  init(_ title: String, systemImage: String, perform: @escaping () -> Void) {
    self.title = title
    self.systemImage = systemImage
    self.perform = perform
  }

  var body: some View {
    Button(action: perform) {
      Label(title, systemImage: systemImage)
        .multilineTextAlignment(.leading)
        .frame(minHeight: 44)
        .contentShape(.rect)
    }
  }
}
