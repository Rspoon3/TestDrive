# Features

## Sneaker Closet (Siri AI Developer Preview demo)

A small sneaker tracker that exercises the Siri AI Developer Preview in iOS 27.3. Run it on a
physical device that supports Apple Intelligence, signed with a development profile. The
preview isn't available in Simulator, to external TestFlight testers, or on the App Store.

| Capability | Where |
| --- | --- |
| Tool intents (`@AppIntent(.tool)`) with titles and descriptions on every intent and parameter | `Intents/Tools/` |
| Generable entity filled in by Siri from the request | `Intents/Entities/SneakerSearch.swift` |
| Entity metadata, plus sensitive (`authenticationPolicy`) and private (`visibility: .internal`) properties | `Intents/Entities/SneakerEntity.swift` |
| Entity queries, including free-text search and Spotlight reindexing | `Intents/Entities/SneakerEntityQuery.swift` |
| Spotlight indexing of entities | `Intents/SneakerSpotlightIndexer.swift` |
| Interactive card snippet that runs an intent from a button | `Intents/Entities/SneakerSnippetCard.swift` |
| Transferable representation for cross-app requests | `Intents/Entities/SneakerEntity+Transferable.swift` |
| Onscreen context via `.appEntityIdentifier` | `Views/SneakerListView/`, `Views/SneakerDetailView/` |
| Intent donations from UI actions | `Views/*/…ViewModel.swift` |
| App skills (`Skills.skillsbundle`) for multi-step requests | `Skills.skillsbundle/Skills/` |
| Destructive tool that asks for confirmation (`requestConfirmation`), plus swipe and button delete in the UI | `Intents/Tools/DeleteSneakerIntent.swift`, `Views/` |
| Voice-only reply adaptation (`systemContext.isVoiceOnly`) | `Intents/Tools/GetSneakerDealIntent.swift` |
| Open intent for Spotlight results; App Shortcut for Spotlight and the Action button | `Intents/OpenSneakerIntent.swift`, `Intents/SneakerShortcuts.swift` |

Things to try with Siri: "Are the sneakers I liked in TestDrive on sale?", "Find Nike sneakers
under $120", "Add Adidas Samba for $100", "Delete the Dunk Low", "Favorite this one" from a sneaker's detail screen, and
"Send my favorite sneakers to my partner in Messages".
  