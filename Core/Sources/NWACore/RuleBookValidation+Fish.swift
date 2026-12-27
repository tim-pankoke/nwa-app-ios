import Foundation

// The check of what a Rule book says about the fish and predators.

extension RuleBookValidation {
  /// What the General Rules on them have wrong.
  static func generalFaults(in ruleBook: RuleBook) -> [String] {
    var faults: [String] = []
    if let fish = ruleBook.fish, !fish.species.isEmpty {
      faults += self.faults(in: fish, season: ruleBook.season)
      let byState = FederalState.allCases.map { fish.species(in: $0, replacedBy: nil) }
      for index in fish.species.indices {
        // A fault that is there in both states is one all the same.
        faults += byState.compactMap { sizesFault(of: $0[index]) }.prefix(1)
      }
    } else {
      faults.append("holds no species")
    }
    if let rules = ruleBook.predatorRules, !rules.isEmpty {
      faults += self.faults(inPredatorRules: rules, season: ruleBook.season)
    } else {
      faults.append("holds no Predator Rule")
    }
    return faults
  }

  /// What a Water of the Rule book has of its own on them, and wrong.
  static func ownFaults(in water: Water, of ruleBook: RuleBook) -> [String] {
    guard water.kind.canHaveRules else {
      return water.fish == nil && water.predatorRules == nil
        ? [] : ["is a Canal Water, and has fish or Predator Rules entered"]
    }
    var faults: [String] = []
    if let fish = water.fish {
      faults += self.faults(in: fish, season: ruleBook.season)
      let there = ruleBook.fish?.species(in: water.state, replacedBy: fish) ?? []
      for name in fish.species.map(\.name) {
        if let species = there.first(where: { $0.name == name }) {
          faults += [sizesFault(of: species)].compactMap(\.self)
        } else {
          faults.append("its species \(name) is none of the Rule book's")
        }
      }
    }
    return faults
      + self.faults(inPredatorRules: water.predatorRules ?? [], season: ruleBook.season)
  }

  /// The notice on lures is one for the whole Water, so that a Predator Rule can
  /// name no Stretch or Bank.
  private static func faults(inPredatorRules rules: [Rule], season: Int) -> [String] {
    rules.enumerated().flatMap { index, rule in
      (faults(in: rule, season: season)
        + (rule.isOfAPart ? ["names Stretches or Banks, but holds for the whole Water"] : []))
        .map { "its Predator Rule \(index + 1) \($0)" }
    }
  }

  /// What the entries have wrong, each on its own.
  private static func faults(in fish: FishRules, season: Int) -> [String] {
    var faults: [String] = []
    let byName = Dictionary(grouping: fish.species, by: \.name)
    for (name, same) in byName.sorted(by: { $0.key < $1.key }) where same.count > 1 {
      faults.append("its species \(name) is there \(same.count) times")
    }
    for (index, species) in fish.species.enumerated() {
      guard !species.name.isBlank else {
        faults.append("its species \(index + 1) has no name")
        continue
      }
      faults += self.faults(in: species, season: season).map { "its species \(species.name) \($0)" }
    }
    return faults
  }

  private static func faults(in species: Species, season: Int) -> [String] {
    let values = [species.values] + species.valuesByState.values
    guard values.contains(where: { $0 != .none }) else { return ["has no value"] }
    let numbers = values.flatMap { [$0.minimumSize, $0.maximumSize, $0.dailyLimit] }
    let hasNumberBelow1 = numbers.compactMap(\.self).contains { $0 < 1 }
    return (hasNumberBelow1 ? ["has a size or a daily limit below 1"] : [])
      + faults(in: values.compactMap(\.closedSeason), season: season)
  }

  /// What is wrong between the sizes that count for a species in the end.
  private static func sizesFault(of species: Species) -> String? {
    guard let maximum = species.values.maximumSize else { return nil }
    guard let minimum = species.values.minimumSize else {
      return "its species \(species.name) has a maximum size without a minimum size"
    }
    return minimum < maximum
      ? nil : "its species \(species.name) has a maximum size not above its minimum size"
  }
}
