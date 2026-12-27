import NWACore
import SwiftUI

/// The sheet of a Water, over the map: first at half height.
struct WaterSheetView: View {
  let sheet: WaterSheet

  @State private var page: WebPage?
  @ScaledMetric private var iconWidth = 24
  @Environment(\.dismiss) private var dismiss
  @Environment(\.openURL) private var openURL

  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 24) {
        header
        answer
        if let rules = sheet.rules { list(of: rules) }
        VStack(alignment: .leading, spacing: 0) {
          action("Route in Apple Karten", systemImage: "arrow.triangle.turn.up.right.diamond") {
            openURL(sheet.directions)
          }
          action("Seite der NWA zu diesem Gewässer", systemImage: "safari") {
            page = WebPage(address: sheet.clubsPage)
          }
        }
      }
      .labelReservedIconWidth(iconWidth)
      .frame(maxWidth: .infinity, alignment: .leading)
      .padding()
      .padding(.top)
    }
    .id(sheet.number)
    .presentationDetents([.medium, .large])
    .presentationBackgroundInteraction(.enabled(upThrough: .medium))
    // Opaque, so that the pins behind it leave the text readable in the sun.
    .presentationBackground(Color(.systemBackground))
    .webPage($page)
  }

  private var header: some View {
    HStack(alignment: .top) {
      VStack(alignment: .leading, spacing: 4) {
        Text(sheet.name)
          .font(.title2.bold())
          .accessibilityAddTraits(.isHeader)
        Text(sheet.numberAndKind)
          .font(.subheadline)
          .foregroundStyle(.secondary)
      }
      Spacer()
      Button("Schließen", systemImage: "xmark", role: .close) { dismiss() }
        .labelStyle(.iconOnly)
        .buttonStyle(.glass)
        .buttonBorderShape(.circle)
    }
  }

  /// The Status with its reason and its next change.
  private var answer: some View {
    VStack(alignment: .leading, spacing: 8) {
      HStack {
        WaterPinView(look: sheet.look).accessibilityHidden(true)
        Text(sheet.answer.title)
          .font(.headline)
          .accessibilityAddTraits(.isHeader)
      }
      Text(sheet.answer.text)
      if let nextChange = sheet.answer.nextChange { Text(nextChange) }
      if let link = sheet.answer.link {
        action(link.title, systemImage: "safari") { page = WebPage(address: link.address) }
      }
    }
  }

  private func list(of rules: WaterSheet.RuleList) -> some View {
    VStack(alignment: .leading, spacing: 16) {
      Text(rules.title)
        .font(.headline)
        .accessibilityAddTraits(.isHeader)
      if let hint = rules.hint { Text(hint) }
      // A Rule has no name of its own, and its row keeps no state: its place in
      // the list is enough to tell it apart.
      ForEach(Array(rules.rules.enumerated()), id: \.offset) { _, rule in
        ListedRuleView(rule: rule)
      }
    }
  }

  /// A button in a line of its own, high enough for the finger.
  private func action(
    _ title: String, systemImage: String, perform: @escaping () -> Void
  ) -> some View {
    Button(action: perform) {
      Label(title, systemImage: systemImage)
        .multilineTextAlignment(.leading)
        .frame(minHeight: 44)
        .contentShape(.rect)
    }
  }
}

/// A Rule in the sheet's list, with its dates and marks.
private struct ListedRuleView: View {
  let rule: WaterSheet.ListedRule

  var body: some View {
    VStack(alignment: .leading, spacing: 4) {
      if let today = rule.today {
        Text(today)
          .font(.caption.bold())
          .padding(.horizontal, 8)
          .padding(.vertical, 2)
          .background(.fill, in: .capsule)
      }
      Text(rule.text)
      if let times = rule.times {
        Label(times, systemImage: "calendar").foregroundStyle(.secondary)
      }
      if let signs = rule.signs {
        Label(signs, systemImage: "signpost.right")
      }
      if let note = rule.note {
        Label(note, systemImage: "info.circle").foregroundStyle(.secondary)
      }
    }
    .font(.subheadline)
    .accessibilityElement(children: .combine)
  }
}
