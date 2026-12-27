import NWACore
import SwiftUI

/// The day that the map shows, above the pins: a button for the choice of another
/// one and, on a Picked day, one that returns to today.
struct DayChoiceView: View {
  let choice: MapModel.DayChoice
  let choose: () -> Void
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
    Button(action: choose) { Label(choice.title, systemImage: "calendar") }
      .buttonStyle(MapButtonStyle(isMarked: choice.isPickedDay))
      .accessibilityLabel(choice.accessibilityLabel)
    if choice.isPickedDay {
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

extension View {
  /// Shows the choice of the day for the map, in a sheet over this view.
  func dayPicker(isPresented: Binding<Bool>, for model: MapModel) -> some View {
    sheet(isPresented: isPresented) {
      if let choice = model.dayChoice {
        DayPickerView(choice: choice, hintAgainst: model.hintAgainstPicking, pick: model.pick)
      }
    }
  }
}

/// A calendar with the days there are to pick. The day counts only once the User
/// confirms it, so that also the one marked at first can be picked.
private struct DayPickerView: View {
  let choice: MapModel.DayChoice
  /// Why a day of the calendar cannot be picked, or none where it can.
  let hintAgainst: (Date) -> String?
  let pick: (Date) -> Void

  @State private var day: Date
  @Environment(\.dismiss) private var dismiss

  init(
    choice: MapModel.DayChoice, hintAgainst: @escaping (Date) -> String?,
    pick: @escaping (Date) -> Void
  ) {
    self.choice = choice
    self.hintAgainst = hintAgainst
    self.pick = pick
    _day = State(initialValue: choice.initialDay)
  }

  var body: some View {
    NavigationStack {
      ScrollView {
        DatePicker("Tag", selection: $day, in: choice.days, displayedComponents: .date)
          .datePickerStyle(.graphical)
          .padding(.horizontal)
      }
      .safeAreaInset(edge: .bottom) {
        if let hint = hintAgainst(day) {
          Label(hint, systemImage: "info.circle")
            .font(.subheadline)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .background(Color(.systemBackground))
        }
      }
      .navigationTitle("Tag wählen")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) {
          Button("Abbrechen", role: .cancel) { dismiss() }
        }
        ToolbarItem(placement: .confirmationAction) {
          Button("Anzeigen") {
            pick(day)
            dismiss()
          }
          .disabled(hintAgainst(day) != nil)
        }
      }
    }
    // Its days are those of the Rules, whatever the phone's own settings are.
    .environment(\.calendar, .berlin)
    .environment(\.timeZone, Calendar.berlin.timeZone)
    .environment(\.locale, .german)
    .presentationDetents([.medium, .large])
  }
}
