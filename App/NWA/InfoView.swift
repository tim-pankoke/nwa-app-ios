import NWACore
import SwiftUI

extension View {
  /// Shows the page "Info" in a sheet over this view.
  func infoPage(isPresented: Binding<Bool>, for model: MapModel) -> some View {
    sheet(isPresented: isPresented) { InfoView(model: model) }
  }
}

/// The page "Info": the Notice on the app, its version and that of its Rules, their
/// sources, and what it does with the User's data.
private struct InfoView: View {
  let model: MapModel

  @State private var page: WebPage?

  var body: some View {
    NavigationStack {
      ScrollView {
        VStack(alignment: .leading, spacing: 24) {
          ForEach(model.info(appVersion: Bundle.main.version).sections, id: \.title) {
            view(of: $0)
          }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
      }
      .navigationTitle("Info")
      .navigationBarTitleDisplayMode(.inline)
      .toolbar {
        ToolbarItem(placement: .cancellationAction) { CloseButton() }
      }
    }
    .webPage($page)
  }

  private func view(of section: Info.Section) -> some View {
    VStack(alignment: .leading, spacing: 8) {
      SheetTitleView(title: section.title)
      ForEach(section.texts, id: \.self) { Text($0) }
      if !section.links.isEmpty {
        VStack(alignment: .leading, spacing: 0) {
          ForEach(section.links, id: \.address) { WebLinkButton(link: $0, page: $page) }
        }
      }
    }
  }
}

extension Bundle {
  /// The version of the app, which the build gives it, such as "1.2.3".
  fileprivate var version: String {
    object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
  }
}
