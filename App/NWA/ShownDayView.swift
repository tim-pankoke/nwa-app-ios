import NWACore
import SwiftUI

/// The day that the map shows, above the pins: a button that lets the User pick another
/// one and, on a Picked day, one that returns to today.
struct ShownDayView: View {
  let day: MapModel.ShownDay
  let pickDay: () -> Void
  let returnToToday: () -> Void

  var body: some View {
    // One below the other where a larger text leaves no room for both in a line.
    ViewThatFits(in: .horizontal) {
      HStack { buttons }
      VStack(alignment: .leading) { buttons }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .padding(.horizontal)
  }

  @ViewBuilder private var buttons: some View {
    Button(action: pickDay) { Label(day.title, systemImage: "calendar") }
      .buttonStyle(MapButtonStyle(isMarked: day.isPickedDay))
      .accessibilityLabel(day.accessibilityLabel)
    if day.isPickedDay {
      // Short, so that both buttons mostly fit in a line, and the map stays in place.
      Button("Heute", systemImage: "arrow.uturn.backward", action: returnToToday)
        .buttonStyle(MapButtonStyle(isMarked: false))
        .accessibilityLabel("Zurück zu heute")
    }
  }
}

/// A button on the map, high enough for the finger. It is opaque, so that the pins
/// behind it leave the text readable in the sun.
private struct MapButtonStyle: ButtonStyle {
  /// Whether it has the look of a Picked day.
  let isMarked: Bool

  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .font(.subheadline.bold())
      .foregroundStyle(isMarked ? Color.white : .primary)
      .padding(.horizontal, 14)
      .frame(minHeight: 44)
      .background(
        (isMarked ? Color.pickedDay : Color(.systemBackground)).shadow(.drop(radius: 2)),
        in: .capsule
      )
      .opacity(configuration.isPressed ? 0.7 : 1)
  }
}

extension Color {
  /// The colour behind a Picked day, on the map and in a sheet: a violet, apart from
  /// the colours of the pins. The text on it is white.
  static let pickedDay = Color(red: 0.42, green: 0.2, blue: 0.62)
}
