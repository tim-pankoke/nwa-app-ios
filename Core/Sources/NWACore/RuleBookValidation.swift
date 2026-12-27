import Foundation

/// The check of a document's content, which `make check` runs on the one that
/// ships with the app.
public enum RuleBookValidation {
  /// A document has fewer bytes than this, so that the app can download it
  /// anywhere: 1 MB.
  private static let sizeLimit = 1_000_000

  /// What is wrong in the document, one sentence per fault, which names the
  /// Season and the Water. An empty list means that the document is valid. One
  /// that cannot be read has no list: its first error is thrown.
  public static func faults(in data: Data) throws(RuleBookDocumentError) -> [String] {
    let document = try RuleBookDocument(data: data)
    var faults: [String] = []
    if data.count >= sizeLimit {
      faults.append("The document has \(data.count) bytes, and must stay below \(sizeLimit)")
    }
    if document.ruleBooks.isEmpty {
      faults.append("The document holds no Rule book")
    }
    for ruleBook in document.ruleBooks {
      faults += self.faults(in: ruleBook).map { "\(ruleBook.season): \($0)" }
    }
    return faults
  }

  /// Each number of the club's list is there once, and each Water of its kind,
  /// so that the counts per kind are those of the list too.
  private static func faults(in ruleBook: RuleBook) -> [String] {
    var faults: [String] = []
    let byNumber = Dictionary(grouping: ruleBook.waters, by: \.number)
    for number in ClubsList.kindByNumber.keys.sorted() where byNumber[number] == nil {
      faults.append("\(number): is missing")
    }
    for (_, same) in byNumber.sorted(by: { $0.key < $1.key }) {
      if same.count > 1 {
        faults.append("\(name(of: same[0])): is there \(same.count) times")
      }
      for water in same {
        let faultsOfTheWater =
          self.faults(in: water) + rulesFaults(in: water, season: ruleBook.season)
          + ownFaults(in: water, of: ruleBook)
        faults += faultsOfTheWater.map { "\(name(of: water)): \($0)" }
      }
    }
    return faults + generalFaults(in: ruleBook)
  }

  private static func faults(in water: Water) -> [String] {
    guard let kind = ClubsList.kindByNumber[water.number] else {
      return ["is no number of the club's list"]
    }
    var faults: [String] = []
    if water.kind != kind {
      faults.append("is of the kind \(water.kind), on the club's list \(kind)")
    }
    if !MapRegion.club.contains(water.place) {
      let place = "\(water.place.latitude), \(water.place.longitude)"
      faults.append("has its place at \(place), outside the club's region")
    }
    if !ClubsList.linksToOwnPage(water) {
      faults.append("links to \(water.page), not to its own page")
    }
    return faults
  }

  /// What the Rules of a Water have wrong beside what no document can hold: a
  /// date that is in no year, a kind that the app doesn't know, or no source.
  private static func rulesFaults(in water: Water, season: Int) -> [String] {
    guard let rules = water.rules else { return [] }
    guard water.kind.canHaveRules else {
      return ["is a Canal Water, and has its Rules entered"]
    }
    return rules.enumerated().flatMap { index, rule in
      faults(in: rule, season: season).map { "its Rule \(index + 1) \($0)" }
    }
  }

  static func faults(in rule: Rule, season: Int) -> [String] {
    (rule.text.allSatisfy(\.isWhitespace) ? ["has no text"] : [])
      + faults(in: rule.periods, season: season)
  }

  /// The days that the year of the Season does not have.
  static func faults(in periods: [Period], season: Int) -> [String] {
    periods.flatMap { [$0.from, $0.to] }.filter { !$0.exists(in: season) }
      .map { "names \($0), which \(season) does not have" }
  }

  private static func name(of water: Water) -> String { "\(water.number) \(water.name)" }
}
