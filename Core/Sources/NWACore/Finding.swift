import Foundation

/// A Part of a Water, which has a Status of its own: a Stretch, or one Bank of
/// it. A Water without Stretches is a single one.
struct WaterPart {
  let stretch: Stretch?
  let bank: Bank?
  /// The Water's own Rules that hold there in its Season.
  let rules: [Rule]
  /// These, and those of the other Seasons that the app has Rules for. Another Season
  /// may split the Water in other ways: only its Rules for all of this Part count.
  private let rulesBySeason: [Int: [Rule]]
  /// Whether bans leave no moment of the year out, also where several of them make
  /// it up.
  let isClosedAllYear: Bool

  /// The Rules are all that the Water has of its own in each Season.
  init(
    stretch: Stretch? = nil, bank: Bank? = nil, in season: Int, with rulesBySeason: [Int: [Rule]]
  ) {
    self.stretch = stretch
    self.bank = bank
    self.rulesBySeason = rulesBySeason.mapValues { rules in
      rules.filter { rule in
        stretch.map { rule.holds(at: $0, on: bank) } ?? !rule.isOfAPart
      }
    }
    rules = self.rulesBySeason[season] ?? []
    let bans = rules.filter {
      $0.kind == .ban && !$0.isOnSite && !$0.isAtNight && $0.weekdays.areTheWholeWeek
    }
    isClosedAllYear =
      bans.contains { $0.periods.isEmpty } || bans.flatMap(\.periods).makeUpTheYear
  }

  /// The Rules that hold there in the part of a day: none in a year for which the app
  /// has no Rules.
  func rules(in dayPart: DayPart) -> [Rule] {
    (rulesBySeason[dayPart.day.year] ?? []).filter { $0.holds(in: dayPart) }
  }
}

extension Water {
  /// Its Parts in the Season: its Stretches, each by its Banks where it has any, or
  /// the whole Water. The Rules are its own in each Season. Without any for this one
  /// nothing tells the Banks of a Stretch apart.
  func parts(in season: Int, with rulesBySeason: [Int: [Rule]]) -> [WaterPart] {
    func part(_ stretch: Stretch?, _ bank: Bank?) -> WaterPart {
      WaterPart(stretch: stretch, bank: bank, in: season, with: rulesBySeason)
    }
    if stretches.isEmpty { return [part(nil, nil)] }
    let hasRules = rulesBySeason[season] != nil
    return stretches.flatMap { stretch in
      hasRules && !stretch.banks.isEmpty
        ? stretch.banks.map { part(stretch, $0) } : [part(stretch, nil)]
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
  /// The moment that the map and the sheets show. The part of a day may be a later
  /// one, or an earlier one.
  let moment: ShownMoment
  /// The one that the Parts share, or limited where they differ.
  let status: Status

  init(of waterParts: [WaterPart], in dayPart: DayPart, at moment: ShownMoment) {
    let others = waterParts.filter { !$0.isClosedAllYear }
    self.init(
      of: others.isEmpty ? waterParts : others,
      closedAllYear: others.isEmpty ? [] : waterParts.filter(\.isClosedAllYear), in: dayPart,
      at: moment)
  }

  private init(
    of waterParts: [WaterPart], closedAllYear: [WaterPart], in dayPart: DayPart,
    at moment: ShownMoment
  ) {
    self.dayPart = dayPart
    self.moment = moment
    self.closedAllYear = closedAllYear
    parts = waterParts.map { Part($0, in: dayPart) }
    let first = parts[0].status
    status = parts.allSatisfy { $0.status == first } ? first : .limited
  }

  /// What they make of it in the part of a day after it.
  var next: Finding { finding(in: dayPart.next) }

  /// What they make of it in another part of a day.
  private func finding(in dayPart: DayPart) -> Finding {
    Finding(
      of: parts.map(\.waterPart), closedAllYear: closedAllYear, in: dayPart, at: moment)
  }

  var report: StatusReport {
    StatusReport(
      status: status, reason: reason, nightBans: moment.isOfPickedDay ? nightBans : [],
      nextChange: NextChange(after: self))
  }
}

extension Finding.Part {
  fileprivate init(_ waterPart: WaterPart, in dayPart: DayPart) {
    self.waterPart = waterPart
    let holding = waterPart.rules(in: dayPart)
    let bans = holding.filter { $0.kind == .ban }
    let limits = holding.filter { $0.kind == .rodsAndBait && !$0.holdsAllYear }
    (status, deciding) =
      if !bans.isEmpty { (.closed, bans) } else { (limits.isEmpty ? .open : .limited, limits) }
  }
}

// The nights before and after a day, in German.

extension Finding {
  /// The bans in the nights before and after the day, each in a sentence. The
  /// finding is that of the day from sunrise to sunset.
  fileprivate var nightBans: [String] {
    [dayPart.previous.previous, dayPart.next].compactMap(ban(inNightFrom:))
  }

  /// The ban in the night that begins with this sunset, such as "In der Nacht zum
  /// 16. Juni ist das Angeln von Sonnenuntergang um 21:52 Uhr bis Mitternacht
  /// verboten.", or none where fishing is allowed in all of it, or where only a ban
  /// of the day itself goes on in it.
  private func ban(inNightFrom sunset: DayPart) -> String? {
    let halves = [sunset, sunset.next]
    let banned = parts.filter { part in halves.contains(where: part.hasAnotherBan(in:)) }
      .map(\.waterPart)
    let bannedHalves = halves.filter { half in banned.contains { $0.isClosed(in: half) } }
    guard let first = bannedHalves.first, let last = bannedHalves.last else { return nil }
    // Where fishing is banned on the day before the night too, or on the one after
    // it, the ban has no beginning, or no end, in the night.
    func reaches(from half: DayPart, to neighbor: DayPart) -> Bool {
      banned.filter { $0.isClosed(in: half) }.allSatisfy { $0.isClosed(in: neighbor) }
    }
    let times = DayPart.times(
      from: reaches(from: first, to: first.previous) ? nil : first,
      until: reaches(from: last, to: last.next) ? nil : last.next)
    let isEverywhere = bannedHalves.allSatisfy { finding(in: $0).status == .closed }
    let scope = isEverywhere ? "" : " an einem Teil des Gewässers"
    let night = sunset.next.day.nightBefore.capitalizedAtItsStart
    return "\(night) ist das Angeln\(scope) \(times) verboten."
  }
}

extension Finding.Part {
  /// Whether it is closed in another part of a day, and by none of the bans that
  /// close it in this one.
  fileprivate func hasAnotherBan(in other: DayPart) -> Bool {
    let then = Finding.Part(waterPart, in: other)
    return then.status == .closed && !then.deciding.contains(where: deciding.contains)
  }
}

extension WaterPart {
  fileprivate func isClosed(in dayPart: DayPart) -> Bool {
    Finding.Part(self, in: dayPart).status == .closed
  }
}

// Why the Status is what it is, in German.

extension Finding {
  fileprivate var reason: String {
    let reason =
      parts.allSatisfy { $0.status == status } ? sharedReason : whereFishingIsAllowed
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
    case .closed:
      longestRuleOfAll.map(reason(for:)) ?? "Angeln ist \(moment.adverb) überall verboten"
    case .limited:
      longestRuleOfAll.map(reason(for:))
        ?? "Ruten und Köder sind \(moment.adverb) überall eingeschränkt, wo Angeln erlaubt ist"
    case .open, .unknown:
      moment.adverbOfStatus.capitalizedAtItsStart
        + " ist das Angeln hier weder gesperrt noch zeitweise eingeschränkt"
        + unlessASignSaysOtherwise(at: parts)
    }
  }

  /// Why the Rule, which holds then, closes or limits the Water, and at night with the
  /// times of that night.
  private func reason(for rule: Rule) -> String {
    let times = rule.times(on: dayPart.day)
    let tonight =
      rule.isAtNight
      ? ", \(moment.dayInWords(atNight: true)) \(rule.nightTimes(in: dayPart))" : ""
    return rule.kind == .ban
      ? "Angeln ist \(times) verboten\(tonight)"
      : "Ruten und Köder sind \(times) eingeschränkt\(tonight)"
  }

  /// Of the Rules whose times decide the Status at each Part, the one that
  /// holds the longest from the part of the day on.
  private var longestRuleOfAll: Rule? {
    parts[0].deciding
      .filter { rule in
        let reason = reason(for: rule)
        return parts.dropFirst().allSatisfy { part in
          part.deciding.contains { self.reason(for: $0) == reason }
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
