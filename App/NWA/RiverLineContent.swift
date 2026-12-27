import MapKit
import NWACore
import SwiftUI

/// A line of a river on the map: in the colour of its look on a white ground, and
/// broken where it is closed.
struct RiverLineContent: MapContent {
  let line: DrawnLine

  var body: some MapContent {
    let coordinates = line.points.map(CLLocationCoordinate2D.init)
    MapPolyline(coordinates: coordinates)
      .stroke(.white, style: StrokeStyle(lineWidth: 6, lineCap: .round, lineJoin: .round))
    MapPolyline(coordinates: coordinates)
      .stroke(
        line.look.color,
        style: StrokeStyle(
          lineWidth: 4, lineCap: .butt, lineJoin: .round, dash: line.isDashed ? [8, 4] : []))
  }
}
