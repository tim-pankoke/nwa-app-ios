import Foundation

/// What a Rule book says about keeping the species, or what one Water has of its
/// own on them.
public struct FishRules: Decodable, Equatable, Sendable {
  public let species: [Species]
  /// Where it comes from, over HTTPS.
  public let sources: [URL]
  /// What the values alone don't say, such as where the sources disagree, and which
  /// one the app follows.
  public let note: String?

  public init(from decoder: any Decoder) throws {
    let content = try decoder.container(keyedBy: CodingKeys.self)
    species = try content.decode([Species].self, forKey: .species)
    sources = try content.decodeWebAddresses(forKey: .sources)
    note = try content.decodeIfPresent(String.self, forKey: .note)
  }

  private enum CodingKeys: CodingKey {
    case species, sources, note
  }
}

extension FishRules {
  /// The species with the values that count at a Water in the state: what the state
  /// says replaces what holds in both, and what the Water has of its own replaces
  /// either.
  func species(in state: FederalState, replacedBy own: FishRules?) -> [Species] {
    species.map { species in
      let ofTheWater = own?.species.first { $0.name == species.name }?.values
      return Species(
        name: species.name,
        values: species.values.replaced(by: species.valuesByState[state])
          .replaced(by: ofTheWater))
    }
  }
}

/// A fish or a crayfish as the Permit names it, or a group of them for which it sets
/// one value.
public struct Species: Decodable, Equatable, Sendable {
  /// Its German name, by which a Water names it too.
  public let name: String
  let values: SpeciesValues
  /// The values that hold in one of the states only.
  let valuesByState: [FederalState: SpeciesValues]

  fileprivate init(name: String, values: SpeciesValues) {
    self.name = name
    self.values = values
    valuesByState = [:]
  }

  public init(from decoder: any Decoder) throws {
    let content = try decoder.container(keyedBy: CodingKeys.self)
    name = try content.decode(String.self, forKey: .name)
    values = try SpeciesValues(from: decoder)
    valuesByState =
      try content.decodeIfPresent([FederalState: SpeciesValues].self, forKey: .inStates) ?? [:]
  }

  private enum CodingKeys: CodingKey {
    case name, inStates
  }
}

extension Species {
  /// What to do with one: it may be kept where the document says nothing else.
  var keeping: Keeping { values.keeping ?? .allowed }

  /// Whether the User may keep one at some time of the year, and may as well put
  /// it back. Only then do its sizes and its daily limit say something.
  var mayBeKept: Bool {
    keeping == .allowed && !(values.closedSeason?.isTheWholeYear ?? false)
  }
}

// Those of its values that say something. The sheet of a Water and the sheet for the Check
// both take them from here, so that the User checks what the app says.

extension Species {
  /// The part of the year in which it may not be caught.
  var closedSeason: Period? { keeping == .allowed ? values.closedSeason : nil }

  /// Between which sizes one may be kept, such as "45 bis 75 cm", or its minimum
  /// size alone.
  var sizes: String? {
    guard mayBeKept, let minimumSize = values.minimumSize else { return nil }
    return values.maximumSize.map { "\(minimumSize) bis \($0) cm" } ?? "\(minimumSize) cm"
  }

  var hasSizeWindow: Bool { mayBeKept && values.maximumSize != nil }

  /// Whether one taken as a bait fish needs no minimum size.
  var hasNoMinimumSizeAsBait: Bool { mayBeKept && values.noMinimumSizeAsBait ?? false }

  /// How many of them one member may keep on a day.
  var dailyLimit: Int? { mayBeKept ? values.dailyLimit : nil }
}

/// What holds for a species. Each value is there on its own, so that a state or a
/// Water replaces only those it names.
struct SpeciesValues: Decodable, Equatable, Sendable {
  /// The part of the year in which it may not be caught.
  let closedSeason: Period?
  /// The minimum and the maximum size of one that may be kept, in centimetres. With
  /// both, it has a Size window.
  let minimumSize: Int?
  let maximumSize: Int?
  /// How many of them one member may keep on a day.
  let dailyLimit: Int?
  let keeping: Keeping?
  let noMinimumSizeAsBait: Bool?

  /// No value at all.
  static let none = SpeciesValues(
    closedSeason: nil, minimumSize: nil, maximumSize: nil, dailyLimit: nil, keeping: nil,
    noMinimumSizeAsBait: nil)

  /// These values, but for those that the others name.
  func replaced(by others: SpeciesValues?) -> SpeciesValues {
    guard let others else { return self }
    return SpeciesValues(
      closedSeason: others.closedSeason ?? closedSeason,
      minimumSize: others.minimumSize ?? minimumSize,
      maximumSize: others.maximumSize ?? maximumSize,
      dailyLimit: others.dailyLimit ?? dailyLimit,
      keeping: others.keeping ?? keeping,
      noMinimumSizeAsBait: others.noMinimumSizeAsBait ?? noMinimumSizeAsBait)
  }
}

/// What to do with a species once it is caught.
enum Keeping: String, Decodable, Sendable {
  /// It may be kept outside its Closed season, within its sizes and daily limit.
  case allowed
  /// It has to be taken out, whatever its size and the day are.
  case required
  /// It has to be put back, whatever its size and the day are.
  case forbidden
}
