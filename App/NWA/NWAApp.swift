import NWACore
import SwiftUI

@main
struct NWAApp: App {
  @State private var notice: AppNoticeModel
  @State private var map: MapModel
  @State private var news: NewsModel
  @Environment(\.scenePhase) private var scenePhase

  init() {
    let launch = Launch(arguments: ProcessInfo.processInfo.arguments, network: WebNetwork())
    _notice = State(initialValue: AppNoticeModel(launch: launch))
    _map = State(initialValue: MapModel(launch: launch))
    _news = State(initialValue: NewsModel(launch: launch))
  }

  var body: some Scene {
    WindowGroup {
      // In the place of the tabs, so that nothing loads before the User confirms it.
      if let notice = notice.notice {
        AppNoticeView(notice: notice, confirm: self.notice.confirm)
      } else {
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
}
