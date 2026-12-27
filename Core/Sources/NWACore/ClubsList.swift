import Foundation

/// The numbers of the club's 60 Waters, as the three lists on its website have
/// them: 30 still waters, 23 rivers and 7 Canal Waters. 785, which has a page
/// there, is on none of them (docs/research/the-clubs-waters-and-rules.md).
public enum ClubsList {
  /// The kind of each Water, by its number.
  public static let kindByNumber: [Int: WaterKind] = Dictionary(
    uniqueKeysWithValues: [
      (WaterKind.still, still), (.river, rivers), (.canal, canals),
    ].flatMap { kind, numbers in numbers.map { ($0, kind) } })

  private static let still = [
    149, 505, 506, 520, 530, 540, 550, 560, 710, 711, 720, 721, 725, 727, 728, 730, 731, 732, 734,
    735, 736, 740, 745, 748, 755, 760, 765, 770, 775, 780,
  ]
  /// 504 is the Alfsee's feeder, a river among the numbers of the lakes.
  private static let rivers = [
    101, 102, 103, 104, 110, 112, 115, 118, 120, 125, 130, 131, 142, 143, 144, 145, 148, 151, 152,
    171, 172, 180, 504,
  ]
  private static let canals = [300, 301, 302, 303, 304, 400, 401]

  /// Whether the Water links to its own page: on the club's website, with its
  /// number and the list of its kind.
  static func linksToOwnPage(_ water: Water) -> Bool {
    guard water.page.host() == ClubsWebsite.address.host(),
      let query = URLComponents(url: water.page, resolvingAgainstBaseURL: false)?.queryItems
    else { return false }
    let list =
      switch water.kind {
      case .still: "still"
      case .river: "fliess"
      case .canal: "kanal"
      }
    return ["section": "gew_einz", "nr": String(water.number), "gewaess": list]
      .allSatisfy { name, value in query.filter { $0.name == name }.map(\.value) == [value] }
  }
}
