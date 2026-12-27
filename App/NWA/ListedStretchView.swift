import NWACore
import SwiftUI

/// A Stretch in the sheet of a Water, with the Status and the Rules of each of
/// its Banks, or of the Stretch as one.
struct ListedStretchView: View {
  let stretch: WaterSheet.ListedStretch

  var body: some View {
    VStack(alignment: .leading, spacing: 16) {
      VStack(alignment: .leading, spacing: 4) {
        Text(stretch.name)
          .bold()
          .accessibilityAddTraits(.isHeader)
        Text(stretch.description)
          .font(.subheadline)
          .foregroundStyle(.secondary)
        if let approximateEnd = stretch.approximateEnd {
          Label(approximateEnd, systemImage: "signpost.right")
            .font(.subheadline)
        }
      }
      // A Bank is there once, and a Stretch as one is its only Part.
      ForEach(stretch.parts, id: \.bank) { ListedPartView(part: $0) }
      ListedRulesView(rules: stretch.rules)
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .padding()
    // An outline, since the grey text is hard to read on a grey ground.
    .overlay { RoundedRectangle(cornerRadius: 16).strokeBorder(.separator) }
  }
}

/// A Bank, or a Stretch as one: its Status with the reason, the bans in the nights
/// beside a Picked day and the next change, and the Rules that hold for this Bank
/// alone.
private struct ListedPartView: View {
  let part: WaterSheet.ListedPart

  var body: some View {
    HStack(alignment: .top) {
      WaterPinView(look: part.look).accessibilityHidden(true)
      VStack(alignment: .leading, spacing: 12) {
        answer
        ListedRulesView(rules: part.rules)
      }
    }
  }

  private var answer: some View {
    VStack(alignment: .leading, spacing: 4) {
      if let bank = part.bank { Text(bank).bold() }
      Text(part.answer.title).bold()
      Text(part.answer.text)
      NightBansView(nightBans: part.answer.nightBans)
      if let nextChange = part.answer.nextChange { Text(nextChange) }
    }
    .font(.subheadline)
    .accessibilityElement(children: .combine)
  }
}
