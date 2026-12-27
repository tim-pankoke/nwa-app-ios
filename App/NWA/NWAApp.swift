import NWACore
import SwiftUI

@main
struct NWAApp: App {
  @State private var map: MapModel
  @State private var news: NewsModel
  @Environment(\.scenePhase) private var scenePhase

  init() {
    let launch = Launch(arguments: ProcessInfo.processInfo.arguments, network: WebNetwork())
    _map = State(initialValue: MapModel(launch: launch))
    _news = State(initialValue: NewsModel(launch: launch))
  }

  var body: some Scene {
    WindowGroup {
      TabView {
        Tab("Karte", systemImage: "map") { WatersMapView(model: map) }
        Tab("News", systemImage: "newspaper") { NewsView(model: news) }
      }
      // Whichever tab is open when the app comes to the front.
      .task(id: scenePhase) {
        if scenePhase == .active { await map.askForNewRules() }
      }
    }
  }
}
