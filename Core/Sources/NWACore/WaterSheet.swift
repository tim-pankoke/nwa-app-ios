import Foundation

/// What the sheet of a Water shows at a moment.
public struct WaterSheet: Equatable, Sendable {
  /// What the User wants to know first: whether fishing is allowed.
  public struct Answer: Equatable, Sendable {
    /// The Status, or whose Rules hold at a Canal Water.
    public let title: String
    /// Why.
    public let text: String
    /// Until when, where the app knows the Rules.
    public let nextChange: String?
    /// The web page that says more.
    public let link: WebLink?
  }

  /// The Water's own Rules through the year.
  public struct RuleList: Equatable, Sendable {
    public let title: String
    /// Those that hold on the day come first.
    public let rules: [ListedRule]
    /// What the list says where it is empty.
    public let hint: String?
  }

  /// A Rule as a line of the list.
  public struct ListedRule: Equatable, Sendable {
    public let text: String
    /// When it holds, or nothing where the signs alone say it.
    public let times: String?
    /// Says that it holds on the day. An On-site Rule never does, since no date
    /// decides whether it holds.
    public let today: String?
    /// The mark of an On-site Rule, with the request to heed the signs.
    public let signs: String?
    /// Where the sources disagree.
    public let note: String?
  }

  public let number: Int
  public let name: String
  public let numberAndKind: String
  /// The colour and the symbol beside the answer: those of the Water's pin.
  public let look: WaterPin.Look
  public let answer: Answer
  /// None where the app has no Rules for the Water at the moment.
  public let rules: RuleList?
  /// The way to the Water by car, in Apple Maps.
  public let directions: URL
  /// The club's own page of the Water.
  public let clubsPage: URL

  /// The sheet of one of the Rule book's Waters.
  public init(_ water: Water, in ruleBook: RuleBook, at moment: Date) {
    let report = ruleBook.statusReport(of: water, at: moment)
    number = water.number
    name = water.name
    numberAndKind = "Nr. \(water.number) · \(water.kind.name)"
    look = WaterPin.Look(report?.status)
    answer = report.map { Answer($0, season: ruleBook.season) } ?? .avn
    rules = ruleBook.rules(of: water, at: moment)
      .map { RuleList($0, season: ruleBook.season, on: Day(of: moment)) }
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

extension WaterSheet.Answer {
  fileprivate init(_ report: StatusReport, season: Int) {
    title = report.status.name
    text = report.reason
    nextChange =
      report.status == .unknown
      ? nil
      : report.nextChange?.text ?? "Das bleibt bis zum Ende der Saison \(season) so."
    link = nil
  }

  /// A Canal Water: the regional association AVN issues the permit there, not
  /// the club.
  fileprivate static let avn = Self(
    title: "Hier gelten die Regeln des AVN",
    text: """
      An den Kanalstrecken gibt der Anglerverband Niedersachsen (AVN) den Erlaubnisschein aus \
      und macht die Regeln, nicht die NWA.
      """,
    nextChange: nil,
    link: WebLink(
      title: "Regeln des AVN",
      address: URL(string: "https://www.av-nds.de/angeln/verbandsgewaesser/mittellandkanal")!))
}

extension WaterSheet.RuleList {
  fileprivate init(_ rules: [Rule], season: Int, on day: Day) {
    title = "Regeln \(season)"
    let (holding, others) = (
      rules.filter { $0.holds(on: day) }, rules.filter { !$0.holds(on: day) }
    )
    self.rules = (holding + others).map { WaterSheet.ListedRule($0, on: day) }
    hint =
      rules.isEmpty
      ? "Dieses Gewässer hat keine eigenen Regeln. Es gelten die allgemeinen des Erlaubnisscheins."
      : nil
  }
}

extension WaterSheet.ListedRule {
  fileprivate init(_ rule: Rule, on day: Day) {
    text = rule.text
    times = rule.times ?? (rule.isOnSite ? nil : "Ganzjährig")
    today = rule.holds(on: day) && !rule.isOnSite ? "Gilt heute" : nil
    signs = rule.isOnSite ? "Regel vor Ort: Bitte die Schilder am Gewässer beachten." : nil
    note = rule.note
  }
}
