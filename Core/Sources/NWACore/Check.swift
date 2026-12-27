import CryptoKit
import Foundation

/// The User's comparison of a Water's Rules with the club's sources. It counts as long
/// as its fingerprint is that of the Rules, so that nobody has to take it back once
/// they change.
struct Check: Decodable, Equatable, Sendable {
  /// The day of it.
  let day: Day
  /// The fingerprint that the Rules had on that day.
  let fingerprint: String

  init(from decoder: any Decoder) throws {
    let content = try decoder.container(keyedBy: CodingKeys.self)
    let date = try content.decode(String.self, forKey: .date)
    guard let day = Day(date) else {
      throw DecodingError.dataCorruptedError(
        forKey: .date, in: content, debugDescription: "\(date) is no day such as 2027-01-31")
    }
    self.day = day
    fingerprint = try content.decode(String.self, forKey: .fingerprint)
  }

  private enum CodingKeys: CodingKey {
    case date, fingerprint
  }
}

extension Water {
  /// The User's Check of the Water, or none where nobody has checked its Rules as they
  /// are now.
  var countingCheck: Check? { check?.fingerprint == fingerprint ? check : nil }

  /// When the User last checked the Rules, or that nobody has checked them as they
  /// are now.
  var checkInWords: String {
    countingCheck.map { "Regeln zuletzt geprüft am \($0.day.start.germanDay)" }
      ?? "Noch nicht geprüft"
  }
}

/// A part of a JSON document as one text, by which two of them can be compared: neither
/// its layout nor the order of anything in it changes the text. It keeps all there is,
/// also what this version of the app does not know.
///
/// The fingerprint of a Water's Rules is worked out from this text, by each installed
/// app and by the command that enters a Check. Another text for the same part would lapse
/// every Check in the apps not yet updated, so it never changes.
struct UnorderedJSON: Decodable {
  let text: String

  init(from decoder: any Decoder) throws {
    if let object = try? decoder.container(keyedBy: Key.self) {
      text = try Self.text(of: object, keys: object.allKeys)
    } else if var list = try? decoder.unkeyedContainer() {
      var values: [String] = []
      while !list.isAtEnd { values.append(try list.decode(Self.self).text) }
      text = "[\(values.sorted().joined(separator: ","))]"
    } else {
      let value = try decoder.singleValueContainer()
      text =
        if let string = try? value.decode(String.self) {
          Self.quoted(string)
        } else if let isTrue = try? value.decode(Bool.self) {
          "\(isTrue)"
        } else if value.decodeNil() {
          "null"
        } else {
          "\(try value.decode(Double.self))"
        }
    }
  }

  /// An object with these of its keys alone, as far as it has them.
  init<Keys: CodingKey>(_ object: KeyedDecodingContainer<Keys>, keys: [Keys]) throws {
    text = try Self.text(of: object, keys: keys)
  }

  private static func text<Keys: CodingKey>(
    of object: KeyedDecodingContainer<Keys>, keys: [Keys]
  ) throws -> String {
    let members = try keys.filter(object.contains).map { key in
      "\(quoted(key.stringValue)):\(try object.decode(Self.self, forKey: key).text)"
    }
    return "{\(members.sorted().joined(separator: ","))}"
  }

  /// A SHA-256 of the text, in hexadecimal digits.
  var fingerprint: String {
    SHA256.hash(data: Data(text.utf8)).map { String(format: "%02x", $0) }.joined()
  }

  private static func quoted(_ string: String) -> String {
    let escaped = string.replacing("\\", with: "\\\\").replacing("\"", with: "\\\"")
    return "\"\(escaped)\""
  }

  /// Any key.
  private struct Key: CodingKey {
    let stringValue: String
    var intValue: Int? { nil }

    init(stringValue: String) { self.stringValue = stringValue }
    init?(intValue: Int) { nil }
  }
}
