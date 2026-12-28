import Foundation

/// What the page "Info" says about the app, from top to bottom.
public struct Info: Equatable, Sendable {
  /// One subject of the page.
  public struct Section: Equatable, Sendable {
    public let title: String
    /// Each is a paragraph of its own.
    public let texts: [String]
    /// The web pages that say more.
    public let links: [WebLink]
  }

  public let sections: [Section]

  /// The document is none where the app has none it can read. The Rule book in use is
  /// the one of the moment.
  init(document: RuleBookDocument?, at moment: Date, appVersion: String) {
    sections = [
      .appNotice,
      .versions(document: document, at: moment, appVersion: appVersion),
      .sources(creditOfLines: document?.creditOfLines),
      .data,
    ]
  }
}

extension Info.Section {
  /// The Notice on the app, at its first launch and at the top of the page.
  static let appNotice = Self(
    title: "Hinweis zur App",
    texts: [
      "Diese App ist inoffiziell: Sie ist keine App der NWA.",
      "Was sie zeigt, kann falsch oder veraltet sein.",
      "Es zählen der Erlaubnisschein und die Schilder am Gewässer.",
    ],
    links: [])

  fileprivate static func versions(
    document: RuleBookDocument?, at moment: Date, appVersion: String
  ) -> Self {
    let ruleBook = document.flatMap { document in
      document.ruleBook(on: moment).map { "Saison \($0.season), Version \(document.version)" }
    }
    return Self(
      title: "Version",
      texts: [
        "Regelwerk: \(ruleBook ?? "keines, das die App lesen kann")", "App: Version \(appVersion)",
      ],
      links: [
        WebLink(
          title: "Quelltext der App auf GitHub",
          address: URL(string: "https://github.com/tim-pankoke/nwa-app-ios")!)
      ])
  }

  /// The credit is none where the document has no Lines.
  fileprivate static func sources(creditOfLines: String?) -> Self {
    let lines = creditOfLines.map { "Die Linien der Flüsse stammen von OpenStreetMap: \($0)." }
    let licence = WebLink(
      title: "Lizenz der Daten von OpenStreetMap",
      address: URL(string: "https://www.openstreetmap.org/copyright")!)
    return Self(
      title: "Quellen",
      texts: [
        """
        Die Regeln stammen aus dem Erlaubnisschein und von der Website der NWA. Die App gibt sie \
        in eigenen Worten wieder.
        """,
        "Die Tiefenkarten und Nachrichten stammen von der Website der NWA.",
      ] + [lines].compactMap(\.self),
      links: [.clubsWebsite] + (lines == nil ? [] : [licence]))
  }

  /// What the app does with the User's data. It has to hold for the code, so whoever adds
  /// a host, a kind of data or a use of it changes this too.
  fileprivate static let data = Self(
    title: "Deine Daten",
    texts: [
      """
      Die App braucht kein Konto. Sie verfolgt dich nicht und wertet nicht aus, wie du sie \
      benutzt.
      """,
      """
      Sie lädt nur von zwei Adressen: Nachrichten und Tiefenkarten von nwaev.de, neue Regeln \
      von GitHub. Was sie lädt, speichert sie auf dem Telefon.
      """,
      "Die Karte kommt von Apple. Webseiten, die du öffnest, lädt Safari.",
      "Dein Standort bleibt auf dem Telefon. Die App speichert und sendet ihn nicht.",
    ],
    links: [])
}
