import Foundation

/// What the sheet of a Water shows at a moment.
public struct WaterSheet: Equatable, Sendable {
  /// What the User wants to know first: whether fishing is allowed.
  public struct Answer: Equatable, Sendable {
    /// The Status, or whose Rules hold at a Canal Water.
    public let title: String
    /// Why.
    public let text: String
    /// The bans in the nights before and after a Picked day, each in a sentence with
    /// its times.
    public let nightBans: [String]
    /// Until when, where the app knows the Rules.
    public let nextChange: String?
    /// The web page that says more.
    public let link: WebLink?
  }

  /// The Stretches of the Water, each with its Status and its Rules.
  public struct StretchList: Equatable, Sendable {
    public let title: String
    /// In the document's order.
    public let stretches: [ListedStretch]
  }

  /// A Stretch as an entry of the list.
  public struct ListedStretch: Equatable, Sendable {
    public let name: String
    /// From where to where it goes.
    public let description: String
    /// Says that one of its ends is approximate, and that the signs count.
    public let approximateEnd: String?
    /// Its Banks, or the Stretch as one where both have the same Rules.
    public let parts: [ListedPart]
    /// The Rules that hold for all of it, ordered as in a `RuleList`.
    public let rules: [ListedRule]
  }

  /// One Bank of a Stretch, or the Stretch as one.
  public struct ListedPart: Equatable, Sendable {
    /// Which Bank it is, or none for the Stretch as one.
    public let bank: String?
    /// The colour and the symbol beside the answer.
    public let look: WaterPin.Look
    public let answer: Answer
    /// The Rules that hold for this Bank alone, ordered as in a `RuleList`.
    public let rules: [ListedRule]
  }

  /// The Water's own Rules through the year that name no Stretch or Bank.
  public struct RuleList: Equatable, Sendable {
    public let title: String
    /// Those that hold on the day come first, then the others, among them every
    /// On-site Rule, both in the document's order.
    public let rules: [ListedRule]
    /// What the list says where it is empty.
    public let hint: String?
  }

  /// A Rule as a line of the list.
  public struct ListedRule: Equatable, Sendable {
    public let text: String
    /// When it holds, or nothing where the signs alone say it.
    public let times: String?
    /// Says that it holds on the day, or in its night.
    public let holding: String?
    /// From when to when a Rule that holds at night only does so in this night, or
    /// by day in the coming one, where it holds on the day.
    public let nightTimes: String?
    /// The mark of an On-site Rule, with the request to heed the signs.
    public let signs: String?
    /// Where the sources disagree.
    public let note: String?
    /// Where the Rule comes from. The app does not show it, only the sheet for the
    /// Check does.
    let source: URL
  }

  /// The club's Depth map of a lake. A `DepthMapModel` loads the picture.
  public struct DepthMap: Equatable, Sendable {
    public let title: String
    /// Where it lies on the club's website.
    public let address: URL
    /// Names the club, whose picture it is.
    public let source: String
    /// The picture's name for VoiceOver.
    public let accessibilityLabel: String
  }

  public let number: Int
  public let name: String
  public let numberAndKind: String
  /// The Picked day that all of it is for, such as "Samstag, 3. Juli 2027", or none
  /// where it is for now.
  public let pickedDay: String?
  /// The colour and the symbol beside the answer: those of the Water's pin.
  public let look: WaterPin.Look
  public let answer: Answer
  /// Says that a Predator Rule holds on the day, and until when.
  public let lureNotice: LureNotice?
  /// None where the Water has no Stretches, or the app no Rules for it at the
  /// moment.
  public let stretches: StretchList?
  /// None where the app has no Rules for the Water at the moment, or where each
  /// is one of a Stretch or a Bank.
  public let rules: RuleList?
  /// None where the app has no Rules for the day's year, and at a Canal Water.
  public let fish: FishList?
  /// None where the club has none of the Water.
  public let depthMap: DepthMap?
  /// The way to the Water by car, in Apple Maps.
  public let directions: URL
  /// The club's own page of the Water.
  public let clubsPage: WebLink
  /// When the User last checked the Water's Rules, or that nobody has checked them as
  /// they are now. None where the app has no Rule book for the day's year, and at a
  /// Canal Water.
  public let check: String?

  public init(_ shown: WaterAtMoment) {
    let (water, report) = (shown.water, shown.statusReport)
    number = water.number
    name = water.name
    numberAndKind = "Nr. \(water.number) · \(water.kind.name)"
    pickedDay = shown.moment.pickedDay
    look = WaterPin.Look(report?.status)
    answer = report.map { Answer($0, season: shown.season) } ?? .avn
    lureNotice = shown.lureNotice
    stretches = StretchList(shown)
    rules = RuleList(shown)
    fish = FishList(shown)
    depthMap = DepthMap(of: water)
    directions = water.place.directions
    clubsPage = WebLink(title: "Seite der NWA zu diesem Gewässer", address: water.page)
    check = shown.ruleBookCounts ? water.checkInWords : nil
  }
}

extension WaterSheet.Answer {
  fileprivate init(_ report: StatusReport, season: Int) {
    title = report.status.name
    text = report.reason
    nightBans = report.nightBans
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
    nightBans: [], nextChange: nil,
    link: WebLink(
      title: "Regeln des AVN",
      address: URL(string: "https://www.av-nds.de/angeln/verbandsgewaesser/mittellandkanal")!))
}

extension WaterSheet.StretchList {
  fileprivate init?(_ shown: WaterAtMoment) {
    let stretches = shown.water.stretches
    guard let rules = shown.rules, !stretches.isEmpty else { return nil }
    let hasBanks = stretches.contains { !$0.banks.isEmpty }
    title = "Regeln \(shown.season) nach Strecke\(hasBanks ? " und Ufer" : "")"
    let reports = shown.partReports
    self.stretches = stretches.map { stretch in
      WaterSheet.ListedStretch(
        stretch, reports: reports.filter { $0.stretch == stretch },
        rules: rules.filter { $0.isOfAPart && $0.holds(at: stretch) }, at: shown)
    }
  }
}

extension WaterSheet.ListedStretch {
  /// The Rules are those that name the Stretch or one of its Banks.
  fileprivate init(
    _ stretch: Stretch, reports: [PartReport], rules: [Rule], at shown: WaterAtMoment
  ) {
    name = stretch.name
    description = stretch.description
    approximateEnd =
      stretch.hasApproximateEnd
      ? "Ein Ende dieser Strecke ist nur ungefähr angegeben. Es zählen die Schilder am Gewässer."
      : nil
    let ofEachBank = rules.filter { rule in
      stretch.banks.allSatisfy { rule.holds(at: stretch, on: $0) }
    }
    self.rules = ofEachBank.listed(at: shown)
    parts = reports.map { part in
      let ofThisBank = rules.filter {
        !ofEachBank.contains($0) && $0.holds(at: stretch, on: part.bank)
      }
      return WaterSheet.ListedPart(
        bank: part.bank.map(\.title), look: WaterPin.Look(part.report.status),
        answer: WaterSheet.Answer(part.report, season: shown.season),
        rules: ofThisBank.listed(at: shown))
    }
  }
}

extension Bank {
  /// Its name on its own, which says from where left and right are seen.
  var title: String {
    let name = name.capitalizedAtItsStart
    return switch self {
    case .left, .right: "\(name) (flussabwärts gesehen)"
    case .north, .east, .south, .west: name
    }
  }
}

extension WaterSheet.RuleList {
  fileprivate init?(_ shown: WaterAtMoment) {
    guard let rules = shown.rules else { return nil }
    let hasStretches = !shown.water.stretches.isEmpty
    let ofTheWholeWater = hasStretches ? rules.filter { !$0.isOfAPart } : rules
    if ofTheWholeWater.isEmpty, !rules.isEmpty { return nil }
    title = "Regeln \(shown.season)\(hasStretches ? " am ganzen Gewässer" : "")"
    self.rules = ofTheWholeWater.listed(at: shown)
    hint =
      rules.isEmpty
      ? "Dieses Gewässer hat keine eigenen Regeln. Es gelten die allgemeinen des Erlaubnisscheins."
      : nil
  }
}

extension WaterSheet.DepthMap {
  fileprivate init?(of water: Water) {
    guard let address = water.depthMap else { return nil }
    title = "Tiefenkarte"
    self.address = address
    source = "Quelle: Website der NWA (nwaev.de)"
    accessibilityLabel = "\(title): \(water.name)"
  }
}

extension [Rule] {
  /// As lines of a list, those that hold on the day first.
  func listed(at shown: WaterAtMoment) -> [WaterSheet.ListedRule] {
    let day = shown.dayPart.day
    let holding = filter { $0.holds(on: day) }
    let others = filter { !$0.holds(on: day) }
    return (holding + others).map { WaterSheet.ListedRule($0, at: shown) }
  }
}

extension WaterSheet.ListedRule {
  fileprivate init(_ rule: Rule, at shown: WaterAtMoment) {
    let dayPart = shown.dayPart
    let holds = rule.holds(on: dayPart.day)
    text = rule.text
    times = rule.times ?? (rule.isOnSite ? nil : "Ganzjährig")
    holding = holds ? "Gilt \(shown.moment.dayInWords(atNight: rule.isAtNight))" : nil
    nightTimes =
      holds && rule.isAtNight ? rule.nightTimes(in: dayPart).capitalizedAtItsStart : nil
    signs = rule.isOnSite ? "Regel vor Ort: Bitte die Schilder am Gewässer beachten." : nil
    note = rule.note
    source = rule.source
  }
}
