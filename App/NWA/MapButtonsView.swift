import MapKit
import NWACore
import SwiftUI

/// The buttons in a column at the edge of the map: the search, the kind of map and the
/// User's location, and the compass while the map is turned.
struct MapButtonsView: View {
  let kindOfMap: KindOfMap
  let isLocationOnTheMap: Bool
  let isTurned: Bool
  let map: Namespace.ID
  let search: () -> Void
  let switchKindOfMap: () -> Void
  let showLocation: () -> Void

  var body: some View {
    VStack(spacing: 8) {
      button("Gewässer suchen", systemImage: "magnifyingglass", action: search)
      button(
        kindOfMap.nameOfSwitch,
        systemImage: kindOfMap == .map ? "globe.europe.africa.fill" : "map.fill",
        action: switchKindOfMap)
      button(
        "Eigenen Standort zeigen", systemImage: isLocationOnTheMap ? "location.fill" : "location",
        action: showLocation)
      // By itself it stays away outside the map's own controls.
      if isTurned { MapCompass(scope: map).mapControlVisibility(.visible) }
    }
    // Larger ones would only cover the map; the system shows their names in large while
    // a finger rests on them.
    .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    .padding(.horizontal)
    .padding(.vertical, 8)
  }

  private func button(
    _ name: String, systemImage: String, action: @escaping () -> Void
  ) -> some View {
    Button(action: action) {
      // As wide as the widest of the symbols, so that the buttons are alike.
      Label(name, systemImage: systemImage).labelStyle(.iconOnly).frame(minWidth: 20)
    }
    .buttonStyle(MapButtonStyle())
    .accessibilityShowsLargeContentViewer { Label(name, systemImage: systemImage) }
  }
}
