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

/// A web page that is open over a view.
struct WebPage: Identifiable {
  let address: URL
  var id: URL { address }
}

extension View {
  /// Opens the web page over the view, while there is one.
  func webPage(_ page: Binding<WebPage?>) -> some View {
    fullScreenCover(item: page) { SafariView(address: $0.address).ignoresSafeArea() }
  }
}
