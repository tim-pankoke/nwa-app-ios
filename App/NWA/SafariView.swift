import NWACore
import SafariServices
import SwiftUI

/// A web page to open in Safari's view.
struct WebPage: Identifiable {
  let address: URL
  var id: URL { address }
}

extension View {
  /// Opens the web page in Safari's view over the app, while there is one.
  func webPage(_ page: Binding<WebPage?>, onClose: (() -> Void)? = nil) -> some View {
    fullScreenCover(item: page, onDismiss: onClose) {
      SafariView(address: $0.address).ignoresSafeArea()
    }
  }
}

/// The button that opens a web page over the view, which has it in `webPage(_:)`.
struct WebLinkButton: View {
  let link: WebLink
  @Binding var page: WebPage?

  var body: some View {
    LineButton(title: link.title, systemImage: "safari") { page = WebPage(address: link.address) }
  }
}

/// Safari's view of a web page, within the app.
private struct SafariView: UIViewControllerRepresentable {
  let address: URL

  func makeUIViewController(context: Context) -> SFSafariViewController {
    SFSafariViewController(url: address)
  }

  func updateUIViewController(_ controller: SFSafariViewController, context: Context) {}
}
