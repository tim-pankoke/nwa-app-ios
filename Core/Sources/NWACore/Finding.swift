import Foundation

/// A Part of a Water, which has a Status of its own: a Stretch, or one Bank of
/// it. A Water without Stretches is a single one.
struct WaterPart {
  let stretch: Stretch?
  let bank: Bank?
  /// The Water's own Rules that hold there.
  let rules: [Rule]
  /// Whether bans leave no moment of the year out, also where several of them make
  /// it up.
  let isClosedAllYear: Bool

  init(stretch: Stretch? = nil, bank: Bank? = nil, rules: [Rule]) {
    self.stretch = stretch
    self.bank = bank
    self.rules =
      stretch.map { stretch in rules.filter { $0.holds(at: stretch, on: bank) } } ?? rules
    let bans = self.rules.filter {
      $0.kind == .ban && !$0.isOnSite && !$0.isAtNight && $0.weekdays.areTheWholeWeek
    }
    isClosedAllYear =
      bans.contains { $0.periods.isEmpty } || bans.flatMap(\.periods).makeUpTheYear
  }
}

extension Water {
  /// Its Parts: its Stretches, each by its Banks where it has any, or the whole
  /// Water. Without Rules nothing tells the Banks of a Stretch apart.
  func parts(with rules: [Rule]?) -> [WaterPart] {
    guard !stretches.isEmpty else { return [WaterPart(rules: rules ?? [])] }
    return stretches.flatMap { stretch in
      guard let rules, !stretch.banks.isEmpty else {
        return [WaterPart(stretch: stretch, rules: rules ?? [])]
      }
      return stretch.banks.map { WaterPart(stretch: stretch, bank: $0, rules: rules) }
    }
  }
}

/// What the Rules make of a Water, or of a single Part of it, in a part of a day.
struct Finding {
  /// What they make of one Part of the Water.
  struct Part {
    let waterPart: WaterPart
    let status: Status
    /// The Rules that decide the Status: none where it is open.
    let deciding: [Rule]
  }

  /// The Parts that make the Status.
  let parts: [Part]
  /// Those closed all year, which make none beside others.
  let closedAllYear: [WaterPart]
  let dayPart: DayPart
  /// The one that the Parts share, or limited where they differ.
  let status: Status

  init(of waterParts: [WaterPart], in dayPart: DayPart) {
    let others = waterParts.filter { !$0.isClosedAllYear }
    self.init(
      of: others.isEmpty ? waterParts : others,
      closedAllYear: others.isEmpty ? [] : waterParts.filter(\.isClosedAllYear), in: dayPart)
  }

  private init(of waterParts: [WaterPart], closedAllYear: [WaterPart], in dayPart: DayPart) {
    self.dayPart = dayPart
    self.closedAllYear = closedAllYear
    parts = waterParts.map { Part($0, in: dayPart) }
    let first = parts[0].status
    status = parts.allSatisfy { $0.status == first } ? first : .limited
  }

  /// What they make of it in the part of a day after it.
  var next: Finding {
    Finding(of: parts.map(\.waterPart), closedAllYear: closedAllYear, in: dayPart.next)
  }

  var report: StatusReport {
    StatusReport(status: status, reason: reason, nextChange: NextChange(after: self))
  }
}

extension Finding.Part {
  fileprivate init(_ waterPart: WaterPart, in dayPart: DayPart) {
    self.waterPart = waterPart
    let holding = waterPart.rules.filter { $0.holds(in: dayPart) }
    let bans = holding.filter { $0.kind == .ban }
    let limits = holding.filter { $0.kind == .rodsAndBait && !$0.holdsAllYear }
    (status, deciding) =
      if !bans.isEmpty { (.closed, bans) } else { (limits.isEmpty ? .open : .limited, limits) }
  }
}

// Why the Status is what it is, in German.

extension Finding {
  fileprivate var reason: String {
    let reason = parts.allSatisfy { $0.status == status } ? sharedReason : whereFishingIsAllowed
    // Where a Part that counts is closed, the reason already says that fishing is
    // allowed nowhere, or only where it names.
    if isClosedSomewhere || closedAllYear.isEmpty { return reason + "." }
    return "\(reason); das ganze Jahr gesperrt: \(names(of: closedAllYear.map { ($0, nil) }))."
  }

  /// Whether a Part that counts is closed.
  private var isClosedSomewhere: Bool { parts.contains { $0.status == .closed } }

  /// Where the Parts share a Status.
  private var sharedReason: String {
    switch status {
    case .closed: longestRuleOfAll?.reason(in: dayPart) ?? "Angeln ist zurzeit überall verboten"
    case .limited:
      longestRuleOfAll?.reason(in: dayPart)
        ?? "Ruten und Köder sind zurzeit überall eingeschränkt, wo Angeln erlaubt ist"
    case .open, .unknown:
      "Zurzeit ist das Angeln hier weder gesperrt noch zeitweise eingeschränkt"
        + unlessASignSaysOtherwise(at: parts)
    }
  }

  /// Of the Rules whose times decide the Status at each Part, the one that
  /// holds the longest from the part of the day on.
  private var longestRuleOfAll: Rule? {
    parts[0].deciding
      .filter { rule in
        let reason = rule.reason(in: dayPart)
        return parts.dropFirst().allSatisfy { part in
          part.deciding.contains { $0.reason(in: dayPart) == reason }
        }
      }
      .max { $0.end(from: dayPart).start < $1.end(from: dayPart).start }
  }

  /// Where the Parts differ: those that are open, and those that are limited
  /// beside closed ones.
  private var whereFishingIsAllowed: String {
    let allowed = parts.filter {
      $0.status == .open || isClosedSomewhere && $0.status == .limited
    }
    let names = names(
      of: allowed.map { ($0.waterPart, $0.status == .limited ? "eingeschränkt" : nil) })
    return
      (isClosedSomewhere
      ? "Angeln ist nur hier erlaubt: "
      : "Ohne zeitweise Einschränkung ist das Angeln nur hier erlaubt: ")
      + names + unlessASignSaysOtherwise(at: allowed)
  }

  private func unlessASignSaysOtherwise(at parts: [Part]) -> String {
    parts.contains { $0.waterPart.rules.contains(where: \.isOnSite) }
      ? ", es sei denn, ein Schild am Gewässer sagt etwas anderes" : ""
  }

  /// The Parts by the names of their Stretches, each with its mark, such as
  /// "Obere Strecke (linkes Ufer, eingeschränkt) und Bucht". It names a Bank
  /// unless the other one is there too, with the same mark.
  private func names(of waterParts: [(WaterPart, mark: String?)]) -> String {
    var names: [String] = []
    for (waterPart, mark) in waterParts {
      guard let stretch = waterPart.stretch else { continue }
      let alike = waterParts.count { $0.0.stretch == stretch && $0.mark == mark }
      let isWhole = stretch.banks.count > 1 && alike == stretch.banks.count
      let details = [isWhole ? nil : waterPart.bank?.name, mark].compactMap(\.self)
      let name =
        details.isEmpty
        ? stretch.name : "\(stretch.name) (\(details.joined(separator: ", ")))"
      if !names.contains(name) { names.append(name) }
    }
    return names.formatted(.list(type: .and).locale(.german))
  }
}

extension Rule {
  /// Why it closes or limits its Water in the part of a day, in which it holds,
  /// and at night with the times of that night.
  fileprivate func reason(in dayPart: DayPart) -> String {
    let times = times(on: dayPart.day)
    let tonight = isAtNight ? ", heute Nacht \(timesTonight(in: dayPart))" : ""
    return kind == .ban
      ? "Angeln ist \(times) verboten\(tonight)"
      : "Ruten und Köder sind \(times) eingeschränkt\(tonight)"
  }
}
