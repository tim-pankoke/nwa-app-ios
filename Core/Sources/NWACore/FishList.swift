import Foundation

extension WaterSheet {
  /// What may be kept at the Water on the day.
  public struct FishList: Equatable, Sendable {
    public let title: String
    /// Where the sources disagree about the fish of this Water.
    public let note: String?
    /// First the species in Closed season on the day, and then those that may not
    /// be kept at all, the sizes, the daily limits and the species that have to be
    /// taken out, as far as there are any.
    public let tables: [FishTable]
  }

  /// One thing that the list says about several species.
  public struct FishTable: Equatable, Sendable {
    public let title: String
    /// In the document's order.
    public let lines: [FishLine]
    /// What it says about them together, or where it has no lines.
    public let hints: [String]
  }

  /// A species with what the table says about it, or its name alone where the
  /// title says it all.
  public struct FishLine: Equatable, Sendable {
    public let species: String
    public let value: String?
  }
}

extension WaterSheet.FishList {
  init?(_ now: WaterAtMoment) {
    guard let species = now.species else { return nil }
    title = "Fische"
    note = now.water.fish?.note
    let others: [WaterSheet.FishTable] = [
      .notToBeKept(of: species), .sizes(of: species), .dailyLimits(of: species),
      .toBeTakenOut(of: species),
    ]
    tables =
      [.closedSeasons(of: species, on: now.part.day)] + others.filter { !$0.lines.isEmpty }
  }
}

extension WaterSheet.FishTable {
  fileprivate static func closedSeasons(of species: [Species], on day: Day) -> Self {
    let lines = lines(of: species.filter { $0.values.keeping ?? .allowed == .allowed }) { values in
      values.closedSeason.flatMap { $0.contains(day.dayOfYear) ? $0.end : nil }
    }
    return Self(
      title: "In der Schonzeit", lines: lines,
      hints: lines.isEmpty ? ["Zurzeit ist keine Art in der Schonzeit."] : [])
  }

  fileprivate static func notToBeKept(of species: [Species]) -> Self {
    Self(
      title: "Nicht entnehmen", lines: names(of: species, keeping: .forbidden),
      hints: ["Immer zurücksetzen."])
  }

  fileprivate static func sizes(of species: [Species]) -> Self {
    let species = species.filter(\.mayBeKept)
    let windows = species.filter { $0.values.maximumSize != nil }
    let withoutSizeAsBait = species.filter(\.hasNoMinimumSizeAsBait)
    var hints: [String] = []
    if !windows.isEmpty {
      hints.append(
        """
        Entnahmefenster für \(windows.inWords): Nur Fische zwischen den beiden Maßen dürfen \
        entnommen werden.
        """)
    }
    if !withoutSizeAsBait.isEmpty {
      hints.append("Kein Mindestmaß als Köderfisch: \(withoutSizeAsBait.inWords).")
    }
    return Self(
      title: windows.isEmpty ? "Mindestmaße" : "Mindest- und Höchstmaße",
      lines: lines(of: species, saying: \.sizes), hints: hints)
  }

  fileprivate static func dailyLimits(of species: [Species]) -> Self {
    Self(
      title: "Höchstens pro Tag",
      lines: lines(of: species.filter(\.mayBeKept)) { $0.dailyLimit.map(String.init) },
      hints: [])
  }

  fileprivate static func toBeTakenOut(of species: [Species]) -> Self {
    Self(
      title: "Immer entnehmen", lines: names(of: species, keeping: .required),
      hints: [
        """
        Nie zurücksetzen, und Fische sofort töten. Für diese Arten gibt es weder Schonzeit noch \
        Mindestmaß.
        """
      ])
  }

  /// A line for each of the species of which the table has something to say.
  private static func lines(
    of species: [Species], saying value: (SpeciesValues) -> String?
  ) -> [WaterSheet.FishLine] {
    species.compactMap { species in
      value(species.values).map { WaterSheet.FishLine(species: species.name, value: $0) }
    }
  }

  private static func names(of species: [Species], keeping: Keeping) -> [WaterSheet.FishLine] {
    species.filter { $0.values.keeping == keeping }
      .map { WaterSheet.FishLine(species: $0.name, value: nil) }
  }
}

extension [Species] {
  /// Their names, such as "Barsch, Hecht und Zander".
  fileprivate var inWords: String {
    map(\.name).formatted(.list(type: .and).locale(.german))
  }
}

extension Period {
  /// The end of a Closed season, such as "bis 15. Mai".
  fileprivate var end: String { isTheWholeYear ? "ganzjährig" : "bis \(to.text)" }
}

extension SpeciesValues {
  /// Between which sizes one may be kept, such as "45 bis 75 cm", or its minimum
  /// size alone.
  fileprivate var sizes: String? {
    switch (minimumSize, maximumSize) {
    case (let minimum?, let maximum?): "\(minimum) bis \(maximum) cm"
    case (let minimum?, nil): "\(minimum) cm"
    case (nil, let maximum?): "bis \(maximum) cm"
    case (nil, nil): nil
    }
  }
}
