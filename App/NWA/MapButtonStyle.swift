import SwiftUI

/// A button on the map or in a sheet, high enough for the finger. It is opaque, so that
/// the pins behind it leave the text readable in the sun.
struct MapButtonStyle: ButtonStyle {
  /// Whether it has the look of a Picked day.
  var isMarked = false

  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .font(.subheadline.bold())
      .foregroundStyle(isMarked ? Color.white : .primary)
      .padding(.horizontal, 14)
      .padding(.vertical, 6)
      .frame(minHeight: 44)
      .background(
        (isMarked ? Color.pickedDay : Color(.systemBackground)).shadow(.drop(radius: 2)),
        // Round at the height of one line, and with room for the symbol at that of more.
        in: .rect(cornerRadius: 22)
      )
      .opacity(configuration.isPressed ? 0.7 : 1)
  }
}
