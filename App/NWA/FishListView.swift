import NWACore
import SwiftUI

/// The fish of a Water in its sheet, one table below the other.
struct FishListView: View {
  let fish: WaterSheet.FishList

  var body: some View {
    VStack(alignment: .leading, spacing: 16) {
      Text(fish.title)
        .font(.headline)
        .accessibilityAddTraits(.isHeader)
      if let note = fish.note {
        Label(note, systemImage: "info.circle")
          .font(.subheadline)
          .foregroundStyle(.secondary)
      }
      ForEach(fish.tables, id: \.title) { FishTableView(table: $0) }
    }
  }
}

/// One table of the fish, such as the minimum sizes.
private struct FishTableView: View {
  let table: WaterSheet.FishTable

  var body: some View {
    VStack(alignment: .leading, spacing: 8) {
      Text(table.title)
        .bold()
        .accessibilityAddTraits(.isHeader)
      ForEach(table.lines, id: \.species) { line in
        HStack(alignment: .firstTextBaseline) {
          Text(line.species)
          Spacer()
          if let value = line.value {
            Text(value).multilineTextAlignment(.trailing)
          }
        }
        .accessibilityElement(children: .combine)
      }
      ForEach(table.hints, id: \.self) { hint in
        Text(hint).foregroundStyle(.secondary)
      }
    }
    .font(.subheadline)
  }
}
