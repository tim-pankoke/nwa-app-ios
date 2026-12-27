import Foundation

/// The check of a document's content, which `make check` runs on the one that
/// ships with the app.
public enum RuleBookValidation {
  /// A document has fewer bytes than this, so that the app can download it
  /// anywhere: 1 MB.
  private static let sizeLimit = 1_000_000

  /// What is wrong in the document, one sentence per fault, which names the
  /// Season and the Water. An empty list means that the document is valid.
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
      faults += self.faults(in: ruleBook.waters).map { "\(ruleBook.season): \($0)" }
    }
    return faults
  }

  /// Each number of the club's list is there once, and each Water of its kind,
  /// so that the counts per kind are those of the list too.
  private static func faults(in waters: [Water]) -> [String] {
    var faults: [String] = []
    let byNumber = Dictionary(grouping: waters, by: \.number)
    for number in ClubsList.kindByNumber.keys.sorted() where byNumber[number] == nil {
      faults.append("\(number): is missing")
    }
    for (_, same) in byNumber.sorted(by: { $0.key < $1.key }) {
      if same.count > 1 {
        faults.append("\(name(of: same[0])): is there \(same.count) times")
      }
      for water in same {
        faults += self.faults(in: water).map { "\(name(of: water)): \($0)" }
      }
    }
    return faults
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

  private static func name(of water: Water) -> String { "\(water.number) \(water.name)" }
}
