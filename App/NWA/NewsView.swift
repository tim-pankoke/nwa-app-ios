import NWACore
import SwiftUI

/// The tab of the club's News items.
struct NewsView: View {
  let model: NewsModel

  @Environment(\.scenePhase) private var scenePhase

  var body: some View {
    NavigationStack {
      content
        .navigationTitle("News")
        .navigationDestination(for: NewsItem.self) { ArticleView(model: model.article(of: $0)) }
    }
    // Also where the app comes back to the front with this tab open.
    .task(id: scenePhase) {
      if scenePhase == .active { await model.open() }
    }
  }

  @ViewBuilder private var content: some View {
    switch model.content {
    case .loading:
      ProgressView("Nachrichten werden geladen")
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    case .items(let items, let asOf, let failure):
      List {
        Section {
          ForEach(items) { item in
            NavigationLink(value: item) { NewsItemView(item: item, model: model) }
          }
        } header: {
          state(asOf: asOf, failure: failure)
        }
      }
      .listStyle(.plain)
      .refreshable { await model.refresh() }
    case .nothing(let title, let text):
      NothingLoadedView(title: title, text: text, systemImage: "newspaper") {
        await model.refresh()
      }
    }
  }

  /// The time the list is from, and why there is no newer one.
  private func state(asOf: String, failure: String?) -> some View {
    VStack(alignment: .leading, spacing: 4) {
      if let failure {
        Text(failure).foregroundStyle(Color.primary)
      }
      Text(asOf)
    }
    .font(.footnote)
  }
}

/// A News item in the list: its title, day and first words, and beside them its
/// picture where it has one.
private struct NewsItemView: View {
  let item: NewsItem
  let model: NewsModel

  @Environment(\.dynamicTypeSize) private var typeSize
  @ScaledMetric private var side = 88

  var body: some View {
    let layout =
      typeSize.isAccessibilitySize
      ? AnyLayout(VStackLayout(alignment: .leading, spacing: 12))
      : AnyLayout(HStackLayout(alignment: .top, spacing: 12))
    layout {
      VStack(alignment: .leading, spacing: 4) {
        Text(item.title).font(.headline)
        if let day = item.germanDay {
          Text(day).font(.subheadline).foregroundStyle(.secondary)
        }
        if !item.excerpt.isEmpty {
          Text(item.excerpt).font(.subheadline)
        }
      }
      .frame(maxWidth: .infinity, alignment: .leading)
      if let address = item.picture {
        NewsPictureView(side: side, round: model.pictureRound) { await model.picture(of: item) }
          .id(address)
      }
    }
    .padding(.vertical, 4)
    .accessibilityElement(children: .combine)
  }
}
