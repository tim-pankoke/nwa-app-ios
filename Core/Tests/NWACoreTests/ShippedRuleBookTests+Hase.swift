import Foundation
import NWACore
import Testing

// The five Waters of the Hase and the Alfsee's feeder in the Rule book that ships with
// the app.

extension ShippedRuleBookTests {
  /// The manor lies on the left Bank, and the club's sketch names that one too.
  @Test(
    "at the Hase 142 the Bank on the side of the manor is closed from 1 October to 31 December",
    arguments: [
      ("2027-01-01T00:00:00+01:00", [.open, .open, .open], .open),
      ("2027-09-30T23:59:59+02:00", [.open, .open, .open], .open),
      ("2027-10-01T00:00:00+02:00", [.closed, .open, .open], .limited),
      ("2027-12-31T23:59:59+01:00", [.closed, .open, .open], .limited),
    ] as [(String, [Status], Status)])
  func theHase142(moment: String, parts: [Status], status: Status) throws {
    let hase = try water(142, at: moment)

    #expect(
      hase.partReports.map(\.stretch.name) == [
        "Gut Stockum bis Natberger Brücke", "Gut Stockum bis Natberger Brücke",
        "Natberger Brücke bis Eisenbahnbrücke Fledder",
      ])
    #expect(hase.partReports.map(\.bank) == [.left, .right, nil])
    #expect(hase.partReports.map(\.report.status) == parts)
    #expect(hase.statusReport?.status == status)
  }

  @Test(
    "the Hase 143 is closed all year from the Schellenbergbrücke to the weir at the Ringlokschuppen, and else open",
    arguments: throughTheYear)
  func theHase143(moment: String) throws {
    let hase = try water(143, at: moment)

    #expect(
      hase.partReports.map(\.stretch.name) == [
        "Eisenbahnbrücke Fledder bis Schellenbergbrücke",
        "Schellenbergbrücke bis Wehr am Ringlokschuppen",
        "Wehr am Ringlokschuppen bis Brücke Halen/Hollage",
      ])
    #expect(hase.partReports.map(\.report.status) == [.open, .closed, .open])
    #expect(hase.partReports.allSatisfy { $0.report.nextChange == nil })
    #expect(hase.statusReport?.status == .open)
    #expect(hase.statusReport?.nextChange == nil)
    #expect(
      hase.statusReport?.reason
        == "Zurzeit ist das Angeln hier weder gesperrt noch zeitweise eingeschränkt; "
        + "das ganze Jahr gesperrt: Schellenbergbrücke bis Wehr am Ringlokschuppen.")
  }

  /// The place of the weir is OpenStreetMap's.
  @Test func theClosureOfTheHase143EndsAtTheWeir() throws {
    let stretches = try water(143).stretches
    let closed = try #require(stretches.first { $0.name.hasPrefix("Schellenbergbrücke bis") })
    let below = try #require(stretches.last)
    let river = FlatLine(try #require(try lines(of: 143).first).points)
    let weir = river.position(of: FlatLine.point([52.27186, 8.06282]))

    let end = river.position(of: FlatLine.point(try #require(closed.ends).to))
    let start = river.position(of: FlatLine.point(try #require(below.ends).from))
    #expect(abs(end - weir) < 5, "\(end - weir) m")
    #expect(start == end)
    #expect(closed.description.contains("bis zum Wehr am Ringlokschuppen"))
    #expect(below.description.hasPrefix("Vom Wehr am Ringlokschuppen"))
    for stretch in [closed, below] {
      #expect(!stretch.description.contains("100 m"))
      #expect(stretch.hasApproximateEnd)
    }
  }

  /// In the sketch the closure ends below the weir that the text names.
  @Test func theHase143SaysWhereTheTextAndTheSketchDisagreeOnTheWeir() throws {
    let note = try #require(try water(143).rules?.first?.note)

    for word in [
      "Seite der NWA", "Erlaubnisschein vom Dezember 2025", "Wehr", "Skizze", "100 m",
      "Die App folgt dem Text.",
    ] {
      #expect(note.contains(word), "\(word)")
    }
  }

  /// 5 January, 26 October, 2 November and 28 December 2027 are Tuesdays, 3 November
  /// is a Wednesday.
  @Test(
    "the Tiefe Hase and the Hase 148 are closed on Tuesdays in November and December",
    arguments: [145, 148],
    [
      ("2027-01-05T12:00:00+01:00", Status.open), ("2027-10-26T12:00:00+02:00", .open),
      ("2027-11-01T23:59:59+01:00", .open), ("2027-11-02T00:00:00+01:00", .closed),
      ("2027-11-02T23:59:59+01:00", .closed), ("2027-11-03T00:00:00+01:00", .open),
      ("2027-12-28T12:00:00+01:00", .closed), ("2027-12-31T12:00:00+01:00", .open),
    ])
  func theHaseOnTuesdays(number: Int, at time: (moment: String, status: Status)) throws {
    #expect(try report(on: number, at: time.moment).status == time.status)
  }

  /// The club names one, on the west Bank, without its place. Two are there.
  @Test func theSideArmsOfTheHase148AreClosedAllYear() throws {
    let arms = ["Oberer Seitenarm unterhalb der K 138", "Unterer Seitenarm unterhalb der K 138"]
    #expect(try closedParts(of: 148, at: "2027-06-15T12:00:00+02:00") == arms)

    let rule = try #require(try water(148).rules?.first { $0.stretches == Set(arms) })
    #expect(rule.text.contains("betreten"))
    for arm in try water(148).stretches.filter({ arms.contains($0.name) }) {
      #expect(arm.description.contains("Zaun"), "\(arm.name)")
    }
  }

  @Test func theSideArmsLieWestOfTheHase148() throws {
    let lines = try lines(of: 148).map { FlatLine($0.points) }
    let river = try #require(lines.first)

    #expect(lines.count == 3)
    for arm in lines.dropFirst() {
      // The last point is the mouth.
      #expect(arm.samples.dropLast(5).allSatisfy { river.bank(at: $0) == .left })
      #expect(arm.distance(to: river) < 5)
    }
  }

  @Test(arguments: throughTheYear)
  func theHase144HasNoRulesOfItsOwnAndIsOpen(moment: String) throws {
    #expect(try water(144).rules?.isEmpty ?? false)
    #expect(try report(on: 144, at: moment).status == .open)
  }

  @Test(arguments: throughTheYear)
  func theAlfseesFeederIsOpenAllYear(moment: String) throws {
    #expect(try report(on: 504, at: moment).status == .open)
  }

  /// The page names the western one, and the Permit the one beside the railway.
  @Test func theAlfseesFeederSaysWhichServiceRoadIsOpenToMembers() throws {
    let rule = try #require(try water(504).rules?.first { $0.kind == .access })

    for word in ["Betriebsweg", "westlichen Ufer", "Bahn", "Süden", "Plakette"] {
      #expect(rule.text.contains(word), "\(word)")
    }
  }

  @Test func theAlfseesFeederSaysWhereTheAlfseeBegins() throws {
    let rules = try #require(try water(504).rules)

    #expect(rules.contains { $0.kind == .other && $0.text.contains("Dreihorstbrücke") })
  }

  /// The Permit allows it at three Waters alone.
  @Test func theSchwarzmundgrundelIsAllowedAsDeadBaitAtThreeWaters() throws {
    let allowed = try waters().filter { water in
      water.rules?.contains {
        $0.kind == .rodsAndBait && $0.text.contains("Schwarzmundgrundeln")
      } ?? false
    }

    #expect(allowed.map(\.number) == [145, 148, 504])
    for water in allowed {
      let rule = try #require(water.rules?.first { $0.text.contains("Schwarzmundgrundeln") })
      #expect(rule.text.contains("tote Köderfische"))
      #expect(rule.periods.isEmpty && rule.stretches.isEmpty)
    }
  }
}
