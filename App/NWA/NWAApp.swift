import NWACore
import SwiftUI

@main
struct NWAApp: App {
  // The app loads nothing yet: what brings its first download brings the
  // adapter that loads.
  @State private var map = MapModel(
    launch: Launch(arguments: ProcessInfo.processInfo.arguments, network: NoNetwork()))

  var body: some Scene {
    WindowGroup {
      WatersMapView(model: map)
    }
  }
}
