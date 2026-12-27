import Foundation
import NWACore
import Testing

@Suite("The sheet of a Water")
struct WaterSheetTests {
  @Test func itNamesTheWaterWithItsNumberAndKind() throws {
    let sheet = try sheet(of: InventedRuleBook.water(505, name: "Mustersee"))

    #expect(sheet.name == "Mustersee")
    #expect(sheet.numberAndKind == "Nr. 505 · Stillgewässer")
  }

  @Test(arguments: ["still", "river"])
  func itSaysThatTheRulesAreNotEnteredYet(kind: String) throws {
    let sheet = try sheet(of: InventedRuleBook.water(kind: kind))

    #expect(sheet.rules.title == "Regeln noch nicht eingetragen")
    #expect(
      sheet.rules.text
        == "Die App kennt die Regeln dieses Gewässers noch nicht. Es gilt der Erlaubnisschein.")
    #expect(sheet.rules.link == nil)
  }

  @Test func atACanalWaterItSaysThatTheAVNIssuesThePermitAndMakesTheRules() throws {
    let sheet = try sheet(of: InventedRuleBook.water(kind: "canal"))

    #expect(sheet.numberAndKind == "Nr. 505 · Kanalstrecke")
    #expect(sheet.rules.title == "Hier gelten die Regeln des AVN")
    #expect(
      sheet.rules.text
        == "An den Kanalstrecken gibt der Anglerverband Niedersachsen (AVN) den Erlaubnisschein aus und macht die Regeln, nicht die NWA."
    )
    #expect(sheet.rules.link?.title == "Regeln des AVN")
    #expect(
      sheet.rules.link?.address.absoluteString
        == "https://www.av-nds.de/angeln/verbandsgewaesser/mittellandkanal")
  }

  @Test func directionsLeadToItsPlaceInAppleMaps() throws {
    let sheet = try sheet(of: InventedRuleBook.water(latitude: 52.48597, longitude: 7.97292))

    #expect(
      sheet.directions.absoluteString
        == "https://maps.apple.com/directions?destination=52.48597,7.97292&mode=driving")
  }

  @Test func theClubsPageIsTheWatersOwn() throws {
    let sheet = try sheet(of: InventedRuleBook.water(505))

    #expect(
      sheet.clubsPage.absoluteString
        == "https://www.nwaev.de/index.php?section=gew_einz&nr=505&gewaess=still")
  }

  private func sheet(of water: [String: Any]) throws -> WaterSheet {
    let document = try RuleBookDocument(
      data: InventedRuleBook.document(seasons: [2027: [water]]))
    return WaterSheet(try #require(document.ruleBooks.first?.waters.first))
  }
}
