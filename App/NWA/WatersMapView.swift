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
    case dayPicker, search, locationHint
  }

  @State private var position: MapCameraPosition
  /// Where the map was when it last came to rest.
  @State private var camera: MapCamera?
  /// How much of the map a Water's sheet covers at first: about the lower half.
  @State private var heightOfSheet: CGFloat = 0
  /// The sheet that was open last, which still shows while it closes.
  @State private var lastOpenSheet: WaterSheet?
  @State private var page: WebPage?
  @State private var dialog: Dialog?
  @State private var location: UsersLocation
  @Namespace private var mapScope
  @Environment(\.scenePhase) private var scenePhase

  init(model: MapModel, permission: LocationPermission) {
    self.model = model
    self.permission = permission
    _position = State(initialValue: .region(MKCoordinateRegion(model.start)))
    _location = State(initialValue: UsersLocation(permission: permission.current))
  }

  var body: some View {
    MapReader { proxy in
      map
        .onMapCameraChange(frequency: .continuous) {
          if let scale = proxy.metresPerPoint { model.zoom(toMetresPerPoint: scale) }
        }
        .onMapCameraChange { camera = $0.camera }
        // The map has no selection of its own: it would know the pins alone, and
        // close the Water again that a tap on a line has opened.
        .onTapGesture { point in
          if let place = proxy.place(at: point) { model.tap(at: place) }
        }
    }
    .onGeometryChange(for: CGFloat.self) {
      $0.size.height / 2
    } action: {
      heightOfSheet = $0
    }
    .overlay(alignment: .bottomTrailing) {
      if let credit = model.creditOfLines { MapCreditView(credit: credit) }
    }
    .overlay(alignment: .topTrailing) {
      MapButtonsView(
        kindOfMap: model.kindOfMap, isLocationOnTheMap: location.isOnTheMap,
        isTurned: camera?.isTurned ?? false, map: mapScope,
        search: { dialog = .search }, switchKindOfMap: model.switchKindOfMap,
        showLocation: { take(location.tap()) })
    }
    .safeAreaInset(edge: .top) {
      VStack(spacing: 8) {
        if let day = model.shownDay {
          ShownDayView(
            day: day, pickDay: { dialog = .dayPicker }, returnToToday: model.returnToToday)
        }
        if let notice = model.notice {
          MapNoticeView(notice: notice, page: $page)
        }
      }
      .background { dialogs(on: Color.clear, overTheSheet: false) }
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
        dialogs(
          on: WaterSheetView(sheet: sheet, returnToToday: model.returnToToday), overTheSheet: true)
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
    // What the map moves to stays above the sheet.
    .safeAreaPadding(.bottom, model.openSheet == nil ? 0 : heightOfSheet)
  }

  /// Opens what a button on the map leads to, over the sheet of a Water or over the map
  /// alone. While the sheet is open, the map can present nothing else.
  private func dialogs(on view: some View, overTheSheet: Bool) -> some View {
    func isOpen(_ dialog: Dialog) -> Binding<Bool> {
      Binding {
        self.dialog == dialog && (model.openSheet != nil) == overTheSheet
      } set: { isOpen in
        if !isOpen { self.dialog = nil }
      }
    }
    return
      view
      .dayPicker(isPresented: isOpen(.dayPicker), for: model)
      .waterSearch(isPresented: isOpen(.search), for: model, goTo: goTo)
      .locationHint(isPresented: isOpen(.locationHint))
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
      // Until the system knows the location, the map stays where it is.
      let here = camera.map(MapCameraPosition.camera) ?? position
      withAnimation { position = .userLocation(fallback: here) }
    case .sayWhereToAllowIt: dialog = .locationHint
    case nil: break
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

extension MapCamera {
  /// Whether north is not at the top, by a degree or more.
  fileprivate var isTurned: Bool { (1...359).contains(heading) }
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
