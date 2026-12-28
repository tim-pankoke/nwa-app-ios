import NWACore
import SwiftUI

extension View {
  /// Shows the search for a Water in a sheet over this view. The Water that the User has
  /// found opens once that sheet is gone, since two cannot open at the same time.
  func waterSearch(
    isPresented: Binding<Bool>, for model: MapModel, goTo: @escaping (Int) -> Void
  ) -> some View {
    modifier(WaterSearchModifier(isPresented: isPresented, model: model, goTo: goTo))
  }
}

private struct WaterSearchModifier: ViewModifier {
  @Binding var isPresented: Bool
  let model: MapModel
  let goTo: (Int) -> Void

  @State private var found: Int?

  func body(content: Content) -> some View {
    content.sheet(isPresented: $isPresented) {
      if let found { goTo(found) }
      found = nil
    } content: {
      WaterSearchView(model: model) { number in
        found = number
        isPresented = false
      }
    }
  }
}

/// A field for a name or a number, and the Waters that match it.
private struct WaterSearchView: View {
  let model: MapModel
  let open: (Int) -> Void

  @State private var text = ""
  /// Whether the field is in use, as it is until the User closes it.
  @State private var isSearching = true
  @Environment(\.dismiss) private var dismiss

  var body: some View {
    let results = model.search(for: text)
    NavigationStack {
      List(results.waters) { water in
        Button {
          open(water.number)
        } label: {
          FoundWaterView(water: water)
        }
      }
      .listStyle(.plain)
      .overlay {
        if let hint = results.hint {
          ContentUnavailableView(hint, systemImage: "magnifyingglass")
        }
      }
      .searchable(
        text: $text, isPresented: $isSearching,
        placement: .navigationBarDrawer(displayMode: .always),
        prompt: "Name oder Nummer"
      )
      .autocorrectionDisabled()
      .navigationTitle("Gewässer suchen")
      .navigationBarTitleDisplayMode(.inline)
    }
    // The button beside the field closes the whole search.
    .onChange(of: isSearching) { if !isSearching { dismiss() } }
  }
}

/// A Water in the list of the search: its number and name, and its Status.
private struct FoundWaterView: View {
  let water: WaterPin

  var body: some View {
    HStack(spacing: 12) {
      WaterPinView(look: water.look).accessibilityHidden(true)
      VStack(alignment: .leading) {
        Text(water.title)
        if let status = water.status {
          Text(status).font(.subheadline).foregroundStyle(.secondary)
        }
      }
      .foregroundStyle(Color.primary)
    }
    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
    .contentShape(.rect)
  }
}
