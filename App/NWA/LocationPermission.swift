import CoreLocation
import NWACore
import Observation

/// The system's permission to show the User's location while the app is in use. It never
/// reads the location itself, which the system's map draws.
@MainActor @Observable
final class LocationPermission: NSObject {
  private(set) var current: UsersLocation.Permission

  @ObservationIgnored private let manager = CLLocationManager()

  override init() {
    current = UsersLocation.Permission(manager.authorizationStatus)
    super.init()
    manager.delegate = self
  }

  /// Lets the system ask the User, which it does only while they have not answered yet.
  func ask() { manager.requestWhenInUseAuthorization() }
}

// The manager calls its delegate on the thread it was made on, which is the main one.
extension LocationPermission: @MainActor CLLocationManagerDelegate {
  func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
    current = UsersLocation.Permission(manager.authorizationStatus)
  }
}

extension UsersLocation.Permission {
  fileprivate init(_ status: CLAuthorizationStatus) {
    switch status {
    case .notDetermined: self = .notAsked
    case .authorizedWhenInUse, .authorizedAlways: self = .allowed
    case .denied, .restricted: self = .refused
    @unknown default: self = .refused
    }
  }
}
