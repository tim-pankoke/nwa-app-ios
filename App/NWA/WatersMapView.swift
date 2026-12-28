import MapKit
import NWACore
import SwiftUI

/// The map with a pin for each Water and, zoomed in, the lines of the rivers. A
/// tap on one opens the Water's sheet.
struct WatersMapView: View {
  let model: MapModel
  let permission: LocationPermission

  /// What the buttons on the map open.
  private enum Dialog {
    case dayPicker, search, locationHint, info
  }

  @State private var position: MapCameraPosition
  /// How much of the map a Water's sheet covers at first.
  @State private var heightUnderTheSheet: CGFloat = 0
  /// The sheet that was open last, which still shows while it closes.
  @State private var lastOpenSheet: WaterSheet?
  @State private var page: WebPage?
  @State private var dialog: Dialog?
  @State private var location: UsersLocation
  @Namespace private var mapScope
  @Environment(\.scenePhase) private var scenePhase
  @Environment(\.dynamicTypeSize) private var dynamicTypeSize

  init(model: MapModel, permission: LocationPermission) {
    self.model = model
    self.permission = permission
    _position = State(initialValue: .region(MKCoordinateRegion(model.start)))
    _location = State(initialValue: UsersLocation(permission: permission.current))
  }

  var body: some View {
    MapReader { proxy in
      dialogs(on: map, overTheSheet: false)
        .onMapCameraChange(frequency: .continuous) {
          if let scale = proxy.metresPerPoint { model.zoom(toMetresPerPoint: scale) }
        }
        .onMapCameraChange { model.turn(to: $0.camera.heading) }
        // The map has no selection of its own: it would know the pins alone, and
        // close the Water again that a tap on a line has opened.
        .onTapGesture { point in
          if let place = proxy.place(at: point) { model.tap(at: place) }
        }
    }
    .onGeometryChange(for: CGFloat.self) { map in
      // The sheet covers the lower half of the whole screen, and the bar with the tabs
      // keeps the map out of a part of that anyway.
      let (inset, height) = (map.safeAreaInsets, map.size.height)
      return (inset.top + height + inset.bottom) / 2 - inset.bottom
    } action: {
      heightUnderTheSheet = $0
    }
    .overlay(alignment: .bottomTrailing) {
      if let credit = model.creditOfLines { MapCreditView(credit: credit) }
    }
    .overlay(alignment: .topTrailing) {
      MapButtonsView(
        kindOfMap: model.kindOfMap, isLocationOnTheMap: location.isOnTheMap,
        isTurned: model.isTurned, map: mapScope,
        search: { dialog = .search }, switchKindOfMap: model.switchKindOfMap,
        showLocation: { take(location.tap()) })
    }
    .overlay {
      if let message = model.message {
        ContentUnavailableView(message, systemImage: "exclamationmark.triangle")
          .background(.background)
      }
    }
    // Above the message, since "Info" says more where the app has no Rules it can read.
    // Across from the other buttons, whose column has no room for one more above a sheet.
    .overlay(alignment: .topLeading) { infoButton }
    .safeAreaInset(edge: .top) {
      VStack(spacing: 8) {
        if let day = model.shownDay {
          ShownDayView(
            day: day, pickDay: { dialog = .dayPicker }, returnToToday: model.returnToToday)
        }
        if let notice = model.notice(inAMuchLargerText: dynamicTypeSize.isAccessibilitySize) {
          MapNoticeView(notice: notice, page: $page)
        }
      }
    }
    .webPage($page)
    // One sheet for whichever Water is open. With `sheet(item:)`, a tap on
    // another pin would bring a second one, which opens at full height.
    .sheet(isPresented: isWaterOpen) {
      if let sheet = model.openSheet ?? lastOpenSheet {
        dialogs(
          on: WaterSheetView(
            sheet: sheet, depthMapModel: model.depthMapModel, returnToToday: model.returnToToday),
          overTheSheet: true)
      }
    }
    .onChange(of: model.openSheet) { before, now in lastOpenSheet = now ?? before }
    .onChange(of: permission.current) { _, now in take(location.permissionChanged(to: now)) }
    // Coming to the front starts it anew, and leaving it ends it.
    .task(id: scenePhase) {
      if scenePhase == .active { await model.stayCurrent() }
    }
    // Around all of the view, or the compass does not turn with the map.
    .mapScope(mapScope)
  }

  private var map: some View {
    Map(position: $position, scope: mapScope) {
      ForEach(model.lines) { RiverLineContent(line: $0) }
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
      }
      if location.isOnTheMap { UserAnnotation() }
    }
    .mapStyle(model.kindOfMap.style)
    // The compass is among the buttons, which would cover the map's own one.
    .mapControls { MapScaleView() }
    .safeAreaPadding(.bottom, model.staysAboveTheSheet ? heightUnderTheSheet : 0)
  }

  /// Opens the Water, and moves the map to it.
  private func goTo(_ number: Int) {
    guard let region = model.goTo(number) else { return }
    withAnimation { position = .region(MKCoordinateRegion(region)) }
  }

  /// Does what the button of the User's location leads to.
  private func take(_ step: UsersLocation.Step?) {
    switch step {
    case .ask: permission.ask()
    case .goThere:
      model.goToTheUsersLocation()
      // Over a sheet at once: on the way to the location, the map would not take in how
      // much of it the sheet covers. Until the system knows the location, it stays where
      // it is.
      withAnimation(model.staysAboveTheSheet ? nil : .default) {
        position = .userLocation(fallback: position)
      }
    case .sayWhereToAllowIt: dialog = .locationHint
    case nil: break
    }
  }

  /// The button that opens the page "Info".
  private var infoButton: some View {
    Button("Info", systemImage: "info.circle") { dialog = .info }
      .labelStyle(.iconOnly)
      .buttonStyle(MapButtonStyle())
      // A larger one would only cover the map; the system shows its name in large while a
      // finger rests on it.
      .dynamicTypeSize(...DynamicTypeSize.accessibility1)
      .accessibilityShowsLargeContentViewer { Label("Info", systemImage: "info.circle") }
      .padding(.horizontal)
      .padding(.vertical, 8)
  }

  /// Opens what a button on the map leads to, over the sheet of a Water or over the map
  /// alone. While the sheet is open, the map can present nothing else.
  private func dialogs(on view: some View, overTheSheet: Bool) -> some View {
    func isPresented(_ wanted: Dialog) -> Binding<Bool> {
      Binding {
        dialog == wanted && (model.openSheet != nil) == overTheSheet
      } set: { isPresented in
        if !isPresented { dialog = nil }
      }
    }
    return
      view
      .dayPicker(isPresented: isPresented(.dayPicker), for: model)
      .waterSearch(isPresented: isPresented(.search), for: model, goTo: goTo)
      .locationHint(isPresented: isPresented(.locationHint))
      .infoPage(isPresented: isPresented(.info), for: model)
  }

  private var isWaterOpen: Binding<Bool> {
    Binding {
      model.openSheet != nil
    } set: { isWaterOpen in
      if !isWaterOpen { model.close() }
    }
  }
}

extension KindOfMap {
  /// How the system's map draws it. The satellite view has the names of the places and
  /// streets too.
  fileprivate var style: MapStyle {
    switch self {
    case .map: .standard(emphasis: .muted, pointsOfInterest: .excludingAll)
    case .satellite: .hybrid(pointsOfInterest: .excludingAll)
    }
  }
}

extension MapProxy {
  /// How many metres of the map a point of the screen shows, measured over 200
  /// points in its upper half, which no sheet or bar covers.
  fileprivate var metresPerPoint: Double? {
    let (left, right) = (CGPoint(x: 100, y: 300), CGPoint(x: 300, y: 300))
    guard let west = convert(left, from: .local), let east = convert(right, from: .local)
    else { return nil }
    return MKMapPoint(west).distance(to: MKMapPoint(east)) / (right.x - left.x)
  }

  fileprivate func place(at point: CGPoint) -> Place? {
    convert(point, from: .local)
      .flatMap { Place(latitude: $0.latitude, longitude: $0.longitude) }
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
