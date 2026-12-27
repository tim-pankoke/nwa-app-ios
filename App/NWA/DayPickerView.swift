import NWACore
import SwiftUI

extension View {
  /// Shows the calendar to pick a day for the map from, in a sheet over this view.
  func dayPicker(isPresented: Binding<Bool>, for model: MapModel) -> some View {
    sheet(isPresented: isPresented) {
      if let shownDay = model.shownDay {
        DayPickerView(shownDay: shownDay, hintAgainst: model.hintAgainstPicking, pick: model.pick)
      }
    }
  }
}

/// A calendar with the days there are to pick. The day counts only once the User
/// confirms it, so that also the one marked at first can be picked.
private struct DayPickerView: View {
  let shownDay: MapModel.ShownDay
  /// Why a day of the calendar cannot be picked, or none where it can.
  let hintAgainst: (Date) -> String?
  let pick: (Date) -> Void

  @State private var day: Date
  @Environment(\.dismiss) private var dismiss

  init(
    shownDay: MapModel.ShownDay, hintAgainst: @escaping (Date) -> String?,
    pick: @escaping (Date) -> Void
  ) {
    self.shownDay = shownDay
    self.hintAgainst = hintAgainst
    self.pick = pick
    _day = State(initialValue: shownDay.initialDay)
  }

  var body: some View {
    NavigationStack {
      ScrollView {
        DatePicker("Tag", selection: $day, in: shownDay.days, displayedComponents: .date)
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
