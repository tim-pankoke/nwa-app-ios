import MapKit
import NWACore
import SwiftUI

/// The map with a pin for each Water. A tap on one opens the Water's sheet.
struct WatersMapView: View {
  let model: MapModel

  /// The sheet that was open last, which still shows while it closes.
  @State private var lastOpenSheet: WaterSheet?
  @State private var page: WebPage?
  @State private var isPickingDay = false
  @Environment(\.scenePhase) private var scenePhase

  var body: some View {
    Map(initialPosition: .region(MKCoordinateRegion(model.start)), selection: openNumber) {
      ForEach(model.pins) { pin in
        Annotation(pin.name, coordinate: CLLocationCoordinate2D(pin.place), anchor: .center) {
          // Larger pins would only cover one another; the sheet has the text.
          WaterPinView(look: pin.look, hasOnSiteRule: pin.hasOnSiteRule)
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            .accessibilityElement()
            .accessibilityLabel(pin.accessibilityLabel)
            .accessibilityAddTraits(.isButton)
            // Opens this very Water, also where another pin covers it.
            .accessibilityAction { model.open(pin.number) }
        }
        .tag(pin.number)
      }
    }
    .mapStyle(.standard(emphasis: .muted, pointsOfInterest: .excludingAll))
    .safeAreaInset(edge: .top) {
      VStack(spacing: 8) {
        if let day = model.shownDay {
          ShownDayView(
            day: day, pickDay: { isPickingDay = true }, returnToToday: model.returnToToday
          )
          .dayPicker(isPresented: isPickingDay(overTheSheet: false), for: model)
        }
        if let notice = model.notice {
          MapNoticeView(notice: notice, page: $page)
        }
      }
    }
    .webPage($page)
    .overlay {
      if let message = model.message {
        ContentUnavailableView(message, systemImage: "exclamationmark.triangle")
          .background(.background)
      }
    }
    // One sheet for whichever Water is open. With `sheet(item:)`, a tap on
    // another pin would bring a second one, which opens at full height.
    .sheet(isPresented: isOpen) {
      if let sheet = model.openSheet ?? lastOpenSheet {
        WaterSheetView(sheet: sheet, returnToToday: model.returnToToday)
          .dayPicker(isPresented: isPickingDay(overTheSheet: true), for: model)
      }
    }
    .onChange(of: model.openSheet) { before, now in lastOpenSheet = now ?? before }
    // Coming to the front starts it anew, and leaving it ends it.
    .task(id: scenePhase) {
      if scenePhase == .active { await model.stayCurrent() }
    }
  }

  private var openNumber: Binding<Int?> {
    Binding {
      model.openSheet?.number
    } set: { number in
      if let number { model.open(number) } else { model.close() }
    }
  }

  /// Whether the User is picking a day, over the sheet of a Water or over the map
  /// alone. While the sheet is open, the map can present nothing else.
  private func isPickingDay(overTheSheet: Bool) -> Binding<Bool> {
    Binding {
      isPickingDay && (model.openSheet != nil) == overTheSheet
    } set: {
      isPickingDay = $0
    }
  }

  private var isOpen: Binding<Bool> {
    Binding {
      model.openSheet != nil
    } set: { isOpen in
      if !isOpen { model.close() }
    }
  }
}

extension CLLocationCoordinate2D {
  init(_ place: Place) {
    self.init(latitude: place.latitude, longitude: place.longitude)
  }
}

extension MKCoordinateRegion {
  init(_ region: MapRegion) {
    let (south, north) = (region.latitudes.lowerBound, region.latitudes.upperBound)
    let (west, east) = (region.longitudes.lowerBound, region.longitudes.upperBound)
    self.init(
      center: CLLocationCoordinate2D(latitude: (south + north) / 2, longitude: (west + east) / 2),
      span: MKCoordinateSpan(latitudeDelta: north - south, longitudeDelta: east - west))
  }
}
