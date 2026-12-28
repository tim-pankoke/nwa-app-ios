import Foundation

/// What the pins and the lines lie on.
public enum KindOfMap: String, Sendable {
  case map
  /// Pictures from above, on which paths and banks show.
  case satellite

  /// The one that the button on the map switches to.
  var other: KindOfMap { self == .map ? .satellite : .map }

  /// The name of that button for VoiceOver, which says what a tap leads to.
  public var nameOfSwitch: String {
    switch other {
    case .map: "Zur Karte wechseln"
    case .satellite: "Zum Satellitenbild wechseln"
    }
  }

  /// The SF Symbol on that button, for what a tap leads to as well.
  public var symbolOfSwitch: String {
    switch other {
    case .map: "map.fill"
    case .satellite: "globe.europe.africa.fill"
    }
  }
}

/// The kind of map that the User has switched to last, kept for the next launch.
struct KeptKindOfMap {
  private static let name = "kind-of-map.txt"

  private let files: KeptFiles

  init(in storage: URL) { files = KeptFiles(folder: "map", in: storage) }

  /// It is the map where none is kept.
  func read() -> KindOfMap {
    files.read(Self.name).flatMap { KindOfMap(rawValue: String(decoding: $0, as: UTF8.self)) }
      ?? .map
  }

  /// Where the phone has no room for it, the one kept before stays.
  func keep(_ kindOfMap: KindOfMap) {
    try? files.write(Data(kindOfMap.rawValue.utf8), as: Self.name)
  }
}
