import NWACore
import SwiftUI

/// A message on the map, above the pins, with its link where it has one.
struct MapNoticeView: View {
  let notice: MapModel.Notice
  @Binding var page: WebPage?

  /// Text of a larger size scrolls within this height, so that the map stays in
  /// sight. At the largest size it cuts through a line, which hints at the rest.
  private static let greatestTextHeight: CGFloat = 264

  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      ScrollView {
        Label(notice.text, systemImage: "exclamationmark.triangle")
          .frame(maxWidth: .infinity, alignment: .leading)
      }
      .scrollBounceBehavior(.basedOnSize)
      .scrollIndicatorsFlash(onAppear: true)
      .frame(maxHeight: Self.greatestTextHeight)
      // As high as its text, where that is lower.
      .fixedSize(horizontal: false, vertical: true)
      if let link = notice.link { WebLinkButton(link: link, page: $page) }
    }
    .font(.subheadline)
    .frame(maxWidth: .infinity, alignment: .leading)
    .padding([.horizontal, .top])
    // The link has room of its own.
    .padding(.bottom, notice.link == nil ? 16 : 4)
    // Opaque, so that the pins behind it leave the text readable in the sun.
    .background(
      Color(.systemBackground).shadow(.drop(radius: 2)), in: .rect(cornerRadius: 16)
    )
    .padding(.horizontal)
  }
}
