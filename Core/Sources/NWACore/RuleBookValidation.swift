import Foundation

/// The check of a document's content, which `make check` runs on the one that
/// ships with the app, and the app on each one it downloads.
public enum RuleBookValidation {
  /// A document has fewer bytes than this, so that the app can download it
  /// anywhere: 1 MB.
  private static let sizeLimit = 1_000_000
  /// The years that a Rule book can be for. The app counts days in them, and crashes
  /// on a year so far off that no calendar has it.
  private static let seasons = 2027...2100

  /// What is wrong in the document, one sentence per fault, which names the
  /// Season and the Water. An empty list means that the document is valid. One
  /// that cannot be read has no list: its first error is thrown.
  public static func faults(in data: Data) throws(RuleBookDocumentError) -> [String] {
    faults(in: try RuleBookDocument(data: data), size: data.count)
  }

  /// The document in the data, or none where it cannot be read or has a fault.
  static func validDocument(in data: Data) -> RuleBookDocument? {
    guard let document = try? RuleBookDocument(data: data),
      faults(in: document, size: data.count).isEmpty
    else { return nil }
    return document
  }

  private static func faults(in document: RuleBookDocument, size: Int) -> [String] {
    var faults: [String] = []
    if size >= sizeLimit {
      faults.append("The document has \(size) bytes, and must stay below \(sizeLimit)")
    }
    if document.ruleBooks.isEmpty {
      faults.append("The document holds no Rule book")
    }
    faults += self.faults(in: document.lines)
    for ruleBook in document.ruleBooks {
      faults += self.faults(in: ruleBook, of: document)
        .map { "\(ruleBook.season): \($0)" }
    }
    return faults
  }

  /// The Season is one of the years above. Each number of the club's list is there once,
  /// and each Water of its kind, so that the counts per kind are those of the list too.
  private static func faults(in ruleBook: RuleBook, of document: RuleBookDocument) -> [String] {
    guard seasons.contains(ruleBook.season) else {
      return ["is no Season from \(seasons.lowerBound) to \(seasons.upperBound)"]
    }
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
          self.faults(in: water) + stretchesFaults(in: water)
          + linesFaults(in: water, lines: document.lines(of: water))
          + rulesFaults(in: water, season: ruleBook.season) + ownFaults(in: water, of: ruleBook)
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
    // The app loads from no other host, and the club's Depth maps lie on its own.
    if let depthMap = water.depthMap,
      !ClubsWebsite.hosts.contains(depthMap.host()?.lowercased() ?? "")
    {
      faults.append("has its Depth map at \(depthMap), not on the club's website")
    }
    return faults
  }

  /// The Rules name a Stretch by its name, so that each needs one of its own.
  private static func stretchesFaults(in water: Water) -> [String] {
    var faults: [String] = []
    for (index, stretch) in water.stretches.enumerated() {
      if stretch.name.isBlank { faults.append("its Stretch \(index + 1) has no name") }
      if stretch.description.isBlank {
        faults.append("its Stretch \(index + 1) has no description")
      }
    }
    for (name, same) in Dictionary(grouping: water.stretches, by: \.name)
      .sorted(by: { $0.key < $1.key }) where same.count > 1 && !name.isBlank
    {
      faults.append("has \(same.count) Stretches with the name \(name)")
    }
    return faults
  }

  /// What the Rules of a Water have wrong beside what no document can hold: a
  /// date that is in no year, a kind or a Bank that the app doesn't know, or no
  /// source.
  private static func rulesFaults(in water: Water, season: Int) -> [String] {
    guard let rules = water.rules else { return [] }
    guard water.kind.canHaveRules else {
      return ["is a Canal Water, and has its Rules entered"]
    }
    return rules.enumerated().flatMap { index, rule in
      (faults(in: rule, season: season) + partFaults(of: rule, in: water).map { "names \($0)" })
        .map { "its Rule \(index + 1) \($0)" }
    }
  }

  static func faults(in rule: Rule, season: Int) -> [String] {
    (rule.text.isBlank ? ["has no text"] : [])
      + faults(in: rule.periods, season: season)
  }

  /// The days that the year of the Season does not have.
  static func faults(in periods: [Period], season: Int) -> [String] {
    periods.flatMap { [$0.from, $0.to] }.filter { !$0.exists(in: season) }
      .map { "names \($0), which \(season) does not have" }
  }

  /// The Stretches and Banks that a Rule names and its Water does not have. A
  /// Bank has to be there at each Stretch that the Rule holds for.
  private static func partFaults(of rule: Rule, in water: Water) -> [String] {
    let unknown = rule.stretches.subtracting(water.stretches.map(\.name)).sorted()
      .map { "the Stretch \($0), which it does not have" }
    if water.stretches.isEmpty, !rule.banks.isEmpty {
      return unknown + ["Banks, but it has no Stretches"]
    }
    return unknown
      + water.stretches.filter(rule.holds(at:)).flatMap { stretch in
        Bank.allCases.filter { rule.banks.contains($0) && !stretch.banks.contains($0) }
          .map { "the Bank \($0), which its Stretch \(stretch.name) does not have" }
      }
  }

  private static func name(of water: Water) -> String { "\(water.number) \(water.name)" }
}
