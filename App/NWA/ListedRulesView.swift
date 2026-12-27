import NWACore
import SwiftUI

/// Rules in the sheet of a Water, one below the other.
struct ListedRulesView: View {
  let rules: [WaterSheet.ListedRule]

  var body: some View {
    // A Rule has no name of its own, and its row keeps no state: its place in
    // the list is enough to tell it apart.
    ForEach(Array(rules.enumerated()), id: \.offset) { _, rule in
      ListedRuleView(rule: rule)
    }
  }
}

/// A Rule with its times and marks.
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
      if let tonight = rule.tonight {
        Label(tonight, systemImage: "moon").foregroundStyle(.secondary)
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
