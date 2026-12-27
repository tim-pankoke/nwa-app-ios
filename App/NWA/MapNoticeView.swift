import NWACore
import SwiftUI

/// A message on the map, above the pins, with its link where it has one.
struct MapNoticeView: View {
  let notice: MapModel.Notice
  @Binding var page: WebPage?

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      Label(notice.text, systemImage: "exclamationmark.triangle")
      if let link = notice.link { WebLinkButton(link: link, page: $page) }
    }
    .font(.subheadline)
    // Larger text would cover the map for as long as the notice holds; the sheet of
    // a Water says it at any size.
    .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    .frame(maxWidth: .infinity, alignment: .leading)
    .padding([.horizontal, .top])
    // The link has room of its own.
    .padding(.bottom, notice.link == nil ? 16 : 4)
    // Opaque, so that the pins behind it leave the text readable in the sun.
    .background(Color(.systemBackground), in: .rect(cornerRadius: 16))
    .shadow(radius: 2)
    .padding(.horizontal)
  }
}
