# Sneaker Closet

A small sneaker tracker that demonstrates the **Siri AI Developer Preview** in iOS 27.3. You keep
a closet of sneakers with their current and usual prices, and Siri can search it, add to it,
favorite sneakers, judge deals, and delete pairs, all by natural language.

The app UI is deliberately thin. Most of the code is the Siri-facing layer, so each capability of
the preview has one concrete, readable example.

## What it does

**In the app**

- Lists your sneakers with brand, price, a "Sale" tag when a pair is below its usual price, and a favorite heart.
- Search, a favorites filter, add a pair, a detail screen, and delete (swipe a row, or a confirmed button on the detail screen).
- A "Try asking Siri" section with example requests.

**With Siri**

| Say | What happens |
| --- | --- |
| "Are the sneakers I liked in TestDrive on sale?" | Siri searches your favorites that are on sale and shows each as a card. |
| "Find Nike sneakers under $120" | Siri fills in a search from your words and runs it. |
| "Add Adidas Samba for $100" | Siri adds the pair, asking for anything you left out. |
| "Favorite this one" | On a sneaker's screen, Siri favorites the sneaker you're looking at. |
| "Is this a good deal?" | Detailed reply on screen, shorter reply when there's no screen (AirPods, CarPlay audio). |
| "Delete the Dunk Low" | Siri asks you to confirm, then deletes it. Cancelling deletes nothing. |
| "Send my favorite sneakers to my partner in Messages" | Siri hands the sneakers to another app as text. |

The sneakers are also indexed in Spotlight, and a "Show My Closet" App Shortcut is available in
Spotlight and on the Action button.

## Requirements

- Xcode 27.3 and the iOS 27.3 SDK. The deployment target is **iOS 27.3**, because the preview APIs are only available there.
- A **physical device that supports Apple Intelligence**, with Siri set up, running the iOS 27.3 beta.
- A development provisioning profile. The Siri AI Developer Preview doesn't reach external TestFlight testers or App Store builds, but internal TestFlight works.
- The app builds and its screens run in Simulator, but Siri integration, Spotlight and app skills should be tested on a device.

The app has one dependency, [SFSymbols](https://github.com/Rspoon3/SFSymbols), pinned to 3.2.1.

## Running it

1. Open `TestDrive.xcodeproj` in Xcode 27.3.
2. Select your device and set your development team under Signing & Capabilities if needed.
3. Build and run. Open the app once so it indexes your sneakers in Spotlight.
4. Try the phrases above. Use the app's name as it appears on your Home Screen ("TestDrive") when a request needs to mention the app.

During the preview, the App Intents API and Siri behavior may change.

## Where the Siri capabilities live

| Capability | File |
| --- | --- |
| Tool intents (`@AppIntent(.tool)`) with titles and descriptions for every intent and parameter | `TestDrive/Intents/Tools/` |
| Entity Siri fills in from your request (`@AppEntity(.generable)`) | `TestDrive/Intents/Entities/SneakerSearch.swift` |
| Entity metadata, a sensitive property (`authenticationPolicy`), a private property (`visibility: .internal`) | `TestDrive/Intents/Entities/SneakerEntity.swift` |
| Entity queries: lookup, free-text search, suggestions, Spotlight reindexing | `TestDrive/Intents/Entities/SneakerEntityQuery.swift` |
| Spotlight indexing and removal | `TestDrive/Intents/SneakerSpotlightIndexer.swift` |
| Interactive card snippet with a button that runs an intent | `TestDrive/Intents/Entities/SneakerSnippetCard.swift` |
| Cross-app handoff (`Transferable`) | `TestDrive/Intents/Entities/SneakerEntity+Transferable.swift` |
| Onscreen context (`.appEntityIdentifier`) | `TestDrive/Views/SneakerListView/`, `TestDrive/Views/SneakerDetailView/` |
| Intent donations from UI actions | the `…ViewModel.swift` files under `TestDrive/Views/` |
| Confirmation before a destructive action | `TestDrive/Intents/Tools/DeleteSneakerIntent.swift` |
| Voice-only reply adaptation (`systemContext.isVoiceOnly`) | `TestDrive/Intents/Tools/GetSneakerDealIntent.swift` |
| App skills for multi-step requests | `TestDrive/Skills.skillsbundle/Skills/` |
| Open intent for Spotlight results, and the App Shortcut | `TestDrive/Intents/OpenSneakerIntent.swift`, `TestDrive/Intents/SneakerShortcuts.swift` |

## Project layout

```text
TestDrive/
├── TestDriveApp.swift          Creates the store, registers dependencies, wires Spotlight
├── Model/                      Sneaker, SneakerBrand, SneakerStore, SneakerNavigator, SneakerSearchCriteria
├── Intents/
│   ├── Entities/               SneakerEntity, its query, SneakerSearch, card snippet
│   ├── Tools/                  Search, Add, SetFavorite, GetDeal, Delete
│   └── …                       Open intent, App Shortcuts, Spotlight indexer, errors
├── Views/                      List, detail and add screens, each with a view model
└── Skills.skillsbundle/        add-sneaker, compare-sneaker-deals, remove-sneaker
TestDriveTests/                 Swift Testing tests for the store and search rules
```

## Design notes

- **Model and entity are separate.** `Sneaker` is the app's own `Codable` data, with the pricing logic. `SneakerEntity` is the copy Siri sees, carrying the Siri-specific metadata. This keeps the store and its tests free of `AppIntents`, and lets `notes` stay private to the app. The cost is a mapping step in `SneakerEntity.init(_:)`.
- **One store, shared with intents.** `SneakerStore` is `@MainActor` (so `Sendable`) and is registered with `AppDependencyManager` at launch. Intents and entity queries receive it with `@Dependency`. Registration has to happen at launch because the system can run an intent before any view exists.
- **Search rules in one place.** The UI and Siri's `SneakerSearch` entity both turn into `SneakerSearchCriteria`, which the store applies.
- **Generable entities use empty values, not `nil`.** Siri fills `SneakerSearch` properties directly, so "no limit" is `0` and "any brand" is an empty array.
- **App Shortcuts stay.** Once an app has any tool intent, its App Shortcuts stop working with Siri but still work in Spotlight and on the Action button, so the "Show My Closet" shortcut is kept for those.
- **Destructive tool asks first.** `DeleteSneakerIntent` calls `requestConfirmation` and never catches the cancellation error, so cancelling can't fall through to a delete.

## Tests

`TestDriveTests/SneakerStoreTests.swift` uses Swift Testing and covers seeding, search filters, add, favorite, remove, persistence, and change notifications. Siri's own behavior can't be unit tested here. Apple's Siri Evaluations framework, which scripts conversations with Siri on a device from a UI test target, is not set up in this project.

## Learn more

- [Siri AI Developer Preview](https://developer.apple.com/documentation/appintents/siri-ai-developer-preview)
- [Bringing custom actions and content to Siri](https://developer.apple.com/documentation/appintents/bringing-custom-actions-and-content-to-siri)
- [Orchestrating complex actions with app skills](https://developer.apple.com/documentation/appintents/orchestrating-complex-actions-with-app-skills)
