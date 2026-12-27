import NWACore
import SafariServices
import SwiftUI

/// Safari's view of a web page, within the app.
private struct SafariView: UIViewControllerRepresentable {
  let address: URL

  func makeUIViewController(context: Context) -> SFSafariViewController {
    SFSafariViewController(url: address)
  }

  func updateUIViewController(_ controller: SFSafariViewController, context: Context) {}
}

/// The button that opens a web page over the view, which has it in `webPage(_:)`.
struct WebLinkButton: View {
  let link: WebLink
  @Binding var page: WebLink?

  var body: some View {
    LineButton(title: link.title, systemImage: "safari") { page = link }
  }
}

extension View {
  /// Opens the web page over the view, while there is one.
  func webPage(_ page: Binding<WebLink?>) -> some View {
    fullScreenCover(item: page) { SafariView(address: $0.address).ignoresSafeArea() }
  }
}
