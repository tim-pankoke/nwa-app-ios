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
        rules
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
    .fullScreenCover(item: $page) { SafariView(address: $0.address).ignoresSafeArea() }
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

  private var rules: some View {
    VStack(alignment: .leading, spacing: 8) {
      Text(sheet.rules.title)
        .font(.headline)
        .accessibilityAddTraits(.isHeader)
      Text(sheet.rules.text)
      if let link = sheet.rules.link {
        action(link.title, systemImage: "safari") { page = WebPage(address: link.address) }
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

/// The web page that is open over the sheet.
private struct WebPage: Identifiable {
  let address: URL
  var id: URL { address }
}
