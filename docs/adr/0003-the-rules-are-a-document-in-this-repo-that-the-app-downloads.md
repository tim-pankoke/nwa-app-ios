# The rules are a document in this repo that the app downloads

The club publishes its rules as free text, scanned tables and drawings on its website. We write them by hand into one structured document, the Rule book, which is part of the app and which the app also downloads in its latest version from this repo's `main` on GitHub. We chose this because a wrong rule can cost a member the Permit: a person has to read the original, the answer has to be there without reception, and a correction must not wait for the App Store.

## Considered Options

- **Reading the rules from the website in the app**: rejected. Text such as "Westseite: vom Hunteteich bis ca. 540 m hinter der Rüschendorfer Str." cannot be turned into dates and banks reliably, and a mistake would go unnoticed.
- **Only shipping the rules with the app**: rejected. Each correction would wait for a review by Apple and for every member to update.
- **A server of our own**: rejected. It has to be paid for, secured and kept alive. The one behind the old app's news returns nothing today.

## Consequences

- What is merged into `main` reaches every phone within hours. So `make check` validates the document, and a Water whose Rules the User has not checked says so in the app.
- The document's address and format are a contract with every installed app. An incompatible format gets a new address, and the old document stays where it is.
- The repo has to stay public, or the download needs another home.
- Somebody has to notice when the club changes a rule. A weekly workflow compares the club's pages with their last known fingerprints and opens an issue.
