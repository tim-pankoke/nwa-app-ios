import SafariServices
import SwiftUI

/// Safari's view of a web page, within the app.
struct SafariView: UIViewControllerRepresentable {
  let address: URL

  func makeUIViewController(context: Context) -> SFSafariViewController {
    SFSafariViewController(url: address)
  }

  func updateUIViewController(_ controller: SFSafariViewController, context: Context) {}
}
