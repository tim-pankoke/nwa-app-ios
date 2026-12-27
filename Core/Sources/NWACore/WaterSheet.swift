import Foundation

/// What the sheet of a Water shows.
public struct WaterSheet: Equatable, Sendable {
  /// What the sheet says about the Rules.
  public struct Rules: Equatable, Sendable {
    public let title: String
    public let text: String
    /// The web page that has them.
    public let link: Link?
  }

  /// A web page, with the text of the button that opens it.
  public struct Link: Equatable, Sendable {
    public let title: String
    public let address: URL
  }

  public let number: Int
  public let name: String
  public let numberAndKind: String
  public let rules: Rules
  /// The way to the Water by car, in Apple Maps.
  public let directions: URL
  /// The club's own page of the Water.
  public let clubsPage: URL

  public init(_ water: Water) {
    number = water.number
    name = water.name
    numberAndKind = "Nr. \(water.number) · \(water.kind.name)"
    rules = water.kind.canHaveRules ? .notEntered : .avn
    directions = Self.directions(to: water.place)
    clubsPage = water.page
  }

  private static func directions(to place: Place) -> URL {
    URL(string: "https://maps.apple.com/directions")!.appending(queryItems: [
      URLQueryItem(name: "destination", value: "\(place.latitude),\(place.longitude)"),
      URLQueryItem(name: "mode", value: "driving"),
    ])
  }
}

extension WaterSheet.Rules {
  /// A Water whose Rules nobody has entered yet.
  fileprivate static let notEntered = Self(
    title: "Regeln noch nicht eingetragen",
    text: "Die App kennt die Regeln dieses Gewässers noch nicht. Es gilt der Erlaubnisschein.",
    link: nil)

  /// A Canal Water: the regional association AVN issues the permit there, not
  /// the club.
  fileprivate static let avn = Self(
    title: "Hier gelten die Regeln des AVN",
    text: """
      An den Kanalstrecken gibt der Anglerverband Niedersachsen (AVN) den Erlaubnisschein aus \
      und macht die Regeln, nicht die NWA.
      """,
    link: .init(
      title: "Regeln des AVN",
      address: URL(string: "https://www.av-nds.de/angeln/verbandsgewaesser/mittellandkanal")!))
}
