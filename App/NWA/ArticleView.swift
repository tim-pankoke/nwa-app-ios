import NWACore
import SwiftUI

/// The Article of a News item, in a layout for the phone.
struct ArticleView: View {
  @State private var model: ArticleModel
  @State private var page: WebPage?
  @Environment(\.dismiss) private var dismiss

  init(model: ArticleModel) { _model = State(initialValue: model) }

  var body: some View {
    content
      .navigationBarTitleDisplayMode(.inline)
      .task { await model.open() }
      .onChange(of: model.content) {
        if model.content == .webPage { open(model.original) }
      }
      .webPage($page) {
        // Behind it is no Article to go back to.
        if model.content == .webPage { dismiss() }
      }
  }

  @ViewBuilder private var content: some View {
    switch model.content {
    case .loading, .webPage:
      ProgressView("Nachricht wird geladen")
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    case .article(let article):
      ScrollView {
        VStack(alignment: .leading, spacing: 16) {
          header(of: article)
          ForEach(Array(article.parts.enumerated()), id: \.offset) { _, part in view(of: part) }
          LineButton(title: "Original auf der Website der NWA", systemImage: "safari") {
            open(model.original)
          }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
      }
    case .nothing(let title, let text):
      NothingLoadedView(title: title, text: text, systemImage: "newspaper") { await model.open() }
    }
  }

  private func header(of article: Article) -> some View {
    VStack(alignment: .leading, spacing: 4) {
      Text(article.title)
        .font(.title2.bold())
        .accessibilityAddTraits(.isHeader)
      if let day = article.germanDay {
        Text(day).font(.subheadline).foregroundStyle(.secondary)
      }
    }
  }

  @ViewBuilder private func view(of part: Article.Part) -> some View {
    switch part {
    case .paragraph(let text): SelectableText(text: text, openLink: open)
    case .smallPrint(let text):
      SelectableText(text: text, style: .footnote, color: .secondaryLabel, openLink: open)
    case .picture(let address):
      NewsPictureView { await model.picture(at: address) }.id(address)
    }
  }

  private func open(_ address: URL) { page = WebPage(address: address) }
}
