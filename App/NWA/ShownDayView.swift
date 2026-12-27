import NWACore
import SwiftUI

/// The day that the map shows, above the pins: a button that lets the User pick another
/// one and, on a Picked day, one that returns to today.
struct ShownDayView: View {
  let day: MapModel.ShownDay
  let pickDay: () -> Void
  let returnToToday: () -> Void

  var body: some View {
    DayRow {
      Button(action: pickDay) { Label(day.title, systemImage: "calendar") }
        .buttonStyle(MapButtonStyle(isMarked: day.isPickedDay))
        .accessibilityLabel(day.accessibilityLabel)
      if day.isPickedDay { ReturnToTodayButton(returnToToday: returnToToday) }
    }
  }
}

/// The Picked day at the top of a Water's sheet, with a button of its own that returns
/// to today, since the sheet covers that of the map at full height. It is opaque, and
/// stays there while the rest of the sheet scrolls.
struct PickedDayView: View {
  /// Such as "Samstag, 3. Juli 2027".
  let day: String
  let returnToToday: () -> Void

  var body: some View {
    DayRow {
      Label(day, systemImage: "calendar")
        .font(.subheadline.bold())
        .foregroundStyle(.white)
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(Color.pickedDay, in: .rect(cornerRadius: 16))
      ReturnToTodayButton(returnToToday: returnToToday)
    }
    .padding(.top, 24)
    .padding(.bottom, 8)
    .background(Color(.systemBackground))
  }
}

/// The day and the button that returns to today, one below the other where a much
/// larger text leaves no room for both in a line.
private struct DayRow<Content: View>: View {
  @ViewBuilder let content: Content

  @Environment(\.dynamicTypeSize) private var dynamicTypeSize

  var body: some View {
    // The same views in either layout, so that they grow with the text.
    let layout =
      dynamicTypeSize.isAccessibilitySize
      ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout())
    layout { content }
      .frame(maxWidth: .infinity, alignment: .leading)
      .padding(.horizontal)
  }
}

private struct ReturnToTodayButton: View {
  let returnToToday: () -> Void

  var body: some View {
    // Short, so that it mostly fits in a line with the day, and the map stays in place.
    Button("Heute", systemImage: "arrow.uturn.backward", action: returnToToday)
      .buttonStyle(MapButtonStyle(isMarked: false))
      .accessibilityLabel("Zurück zu heute")
  }
}

/// A button on the map or in a sheet, high enough for the finger. It is opaque, so that
/// the pins behind it leave the text readable in the sun.
private struct MapButtonStyle: ButtonStyle {
  /// Whether it has the look of a Picked day.
  let isMarked: Bool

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

extension Color {
  /// The colour behind a Picked day, on the map and in a sheet: a violet, apart from
  /// the colours of the pins. The text on it is white.
  static let pickedDay = Color(red: 0.42, green: 0.2, blue: 0.62)
}
