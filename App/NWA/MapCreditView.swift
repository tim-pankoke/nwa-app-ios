import SwiftUI

/// Whom the map names for the lines of the rivers, in a corner of it.
struct MapCreditView: View {
  let credit: String

  var body: some View {
    Text(credit)
      .font(.caption2)
      .padding(4)
      .background(Color(.systemBackground), in: .rect(cornerRadius: 4))
      .padding(8)
  }
}
