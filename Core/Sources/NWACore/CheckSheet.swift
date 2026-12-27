import Foundation

/// The Waters that a sheet for the Check is about.
package enum CheckScope: Equatable {
  case all
  /// Those whose Rules nobody has checked as they are now. No Canal Water is among them,
  /// since the app has no Rules for it.
  case unchecked
  /// Those with these numbers.
  case waters([Int])

  /// Reads what the User gives the command: nothing for all, `unchecked`, or numbers.
  package init(words: [String]) throws(CheckRefusal) {
    switch words {
    case []: self = .all
    case ["unchecked"]: self = .unchecked
    default:
      let unknown = words.filter { Int($0) == nil }
      guard unknown.isEmpty else {
        throw CheckRefusal(unknown.map { "\($0) is no number of a Water" })
      }
      self = .waters(words.compactMap { Int($0) })
    }
  }
}

/// The sheet by which the User checks the Waters, as `make sheet-for-check` writes it: what
/// the app states about each, beside the links to the club's sources.
package enum CheckSheet {
  /// The sheet as Markdown, for the Rule book of the newest Season. It refuses a number
  /// that no Water has.
  package static func markdown(
    of document: RuleBookDocument, for scope: CheckScope
  ) throws -> String {
    guard let ruleBook = document.newestRuleBook else {
      throw CheckRefusal(["The document holds no Rule book"])
    }
    let waters = try ruleBook.waters(in: scope)
    // What the app states is that of a moment, but only the order of the Rules depends on
    // which one.
    let moment = ShownMoment(now: Day(firstOf: ruleBook.season).noon)
    let sections = waters.compactMap {
      ruleBook.water($0.number, at: moment, among: document.ruleBooks)?.blocksToCheck
    }
    let allChecked =
      scope == .unchecked && waters.isEmpty ? ["Alle Gewässer sind geprüft."] : []
    return (introduction(to: ruleBook, of: document) + allChecked + sections.joined())
      .joined(separator: "\n\n") + "\n"
  }

  private static func introduction(
    to ruleBook: RuleBook, of document: RuleBookDocument
  ) -> [String] {
    [
      "# Prüfung der Gewässer \(ruleBook.season)",
      """
      Das Regelwerk hat die Version \(document.version). Vergleiche alles, was zu einem \
      Gewässer hier steht, mit seiner Seite und den Quellen. Stimmt es, trägt \
      `make enter-check WATERS='<Nummern>'` die Prüfung ein (docs/setup.md).
      """,
      """
      Eine Prüfung gilt für das, was ein Gewässer selbst hat. Die allgemeinen Regeln des \
      Erlaubnisscheins zu Fischen und Raubfischen stehen deshalb nicht hier.
      """,
    ]
  }
}

extension RuleBook {
  /// Its Waters in the scope, in the document's order.
  fileprivate func waters(in scope: CheckScope) throws(CheckRefusal) -> [Water] {
    switch scope {
    case .all: return waters
    case .unchecked:
      return waters.filter { $0.kind.canHaveRules && $0.countingCheck == nil }
    case .waters(let numbers):
      let unknown = Set(numbers).subtracting(waters.map(\.number)).sorted()
      guard unknown.isEmpty else { throw CheckRefusal(unknown.map(CheckRefusal.noWater)) }
      return waters.filter { numbers.contains($0.number) }
    }
  }
}

// What the sheet says about a Water, in blocks of Markdown with a blank line between them.

extension WaterAtMoment {
  fileprivate var blocksToCheck: [String] {
    let sheet = WaterSheet(self)
    var blocks = ["## \(sheet.number) \(sheet.name)"]
    if let check = sheet.check { blocks.append(check) }
    blocks.append("[\(sheet.clubsPage.title)](\(sheet.clubsPage.address))")
    guard rules != nil else { return blocks + [sheet.answer.text] }
    blocks += ["### Status \(season)", list(statusThroughTheYear)]
    if let stretches = sheet.stretches {
      blocks.append("### \(stretches.title)")
      blocks += zip(water.stretches, stretches.stretches).flatMap(self.blocks)
    }
    if let rules = sheet.rules {
      blocks += ["### \(rules.title)", rules.hint ?? list(rules.rules)]
    }
    return blocks + blocksOnPredators + blocksOnFish
  }

  private func blocks(
    of stretch: Stretch, as listed: WaterSheet.ListedStretch
  ) -> [String] {
    var blocks = ["#### \(listed.name)", listed.description]
    if let approximateEnd = listed.approximateEnd { blocks.append(approximateEnd) }
    if let ends = stretch.ends {
      blocks.append(
        """
        Auf der Karte, flussabwärts gesehen: \
        [Anfang](\(ends.from.link(toItAs: "Anfang"))), [Ende](\(ends.to.link(toItAs: "Ende")))
        """)
    }
    for (part, periods) in zip(listed.parts, statusThroughTheYear(at: stretch)) {
      if let bank = part.bank { blocks.append("**\(bank)**") }
      blocks += ["Status:", list(periods)]
      if !part.rules.isEmpty { blocks += ["Regeln:", list(part.rules)] }
    }
    if !listed.rules.isEmpty {
      blocks += ["Regeln der ganzen Strecke:", list(listed.rules)]
    }
    return blocks
  }

  /// The Water's own Predator Rules, or that it has none in the place of the general one.
  private var blocksOnPredators: [String] {
    guard let rules = water.predatorRules else { return [] }
    return [
      "### Raubfischschonzeit",
      rules.isEmpty ? "Die allgemeine gilt hier nicht." : list(rules.listed(at: self)),
    ]
  }

  /// The species of which the Water has something of its own, each with all that holds for
  /// it there.
  private var blocksOnFish: [String] {
    guard let own = water.fish else { return [] }
    let lines = (species ?? []).compactMap { species in
      own.species.first { $0.name == species.name }.map { own in
        "- **\(species.name):** \(species.inWords(besideOwn: own.values))"
      }
    }
    let sources = own.sources.map { "[Quelle](\($0))" }.joined(separator: ", ")
    return ["### Fische"] + (lines.isEmpty ? [] : [lines.joined(separator: "\n")])
      + (own.note.map { ["Hinweis: \($0)"] } ?? []) + [sources]
  }

  private func list(_ periods: [StatusPeriod]) -> String {
    periods.map { "- **\($0.times):** \($0.status)" }.joined(separator: "\n")
  }

  private func list(_ rules: [WaterSheet.ListedRule]) -> String {
    rules.map { rule in
      let details = [
        "**\(rule.text)**", rule.times.map { "\($0)." }, rule.signs, "[Quelle](\(rule.source))",
      ]
      let note = rule.note.map { "\n  - Hinweis: \($0)" } ?? ""
      return "- \(details.compactMap(\.self).joined(separator: " "))\(note)"
    }
    .joined(separator: "\n")
  }
}

extension Species {
  /// What holds for it, such as "Schonzeit 15. März bis 15. Mai, Mindestmaß 45 cm,
  /// höchstens 3 pro Tag". It names bait where the Water's own values do.
  fileprivate func inWords(besideOwn own: SpeciesValues) -> String {
    switch keeping {
    case .required: return "immer entnehmen"
    case .forbidden: return "nicht entnehmen"
    case .allowed: break
    }
    let closedSeason = values.closedSeason.map {
      "Schonzeit \($0.isTheWholeYear ? Period.allYear : $0.text)"
    }
    guard mayBeKept else { return closedSeason ?? "" }
    let size = values.sizes.map {
      "\(values.maximumSize == nil ? "Mindestmaß" : "Entnahmefenster") \($0)"
    }
    let bait: String? =
      hasNoMinimumSizeAsBait
      ? "kein Mindestmaß als Köderfisch"
      : own.noMinimumSizeAsBait.map { _ in "auch als Köderfisch" }
    let limit = values.dailyLimit.map { "höchstens \($0) pro Tag" }
    return [closedSeason, size, bait, limit].compactMap(\.self).joined(separator: ", ")
  }
}

extension Place {
  /// The address of the point in Apple Maps, with its name there.
  fileprivate func link(toItAs name: String) -> String {
    "https://maps.apple.com/?ll=\(latitude),\(longitude)&q=\(name)"
  }
}
