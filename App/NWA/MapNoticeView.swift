import NWACore
import SwiftUI

/// A message on the map, above the pins, with its link.
struct MapNoticeView: View {
  let notice: MapModel.Notice
  let openLink: () -> Void

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      Label(notice.text, systemImage: "exclamationmark.triangle")
      Button(action: openLink) {
        Label(notice.link.title, systemImage: "safari")
          .frame(minHeight: 44)
          .contentShape(.rect)
      }
    }
    .font(.subheadline)
    .frame(maxWidth: .infinity, alignment: .leading)
    .padding([.horizontal, .top])
    .padding(.bottom, 4)
    // Opaque, so that the pins behind it leave the text readable in the sun.
    .background(Color(.systemBackground), in: .rect(cornerRadius: 16))
    .shadow(radius: 2)
    .padding(.horizontal)
  }
}
