# Features

## Contact Ranking (REF-174)

On-device heuristic that drops bad contacts and puts likely-real relationships first, ported from
`contact-sync-ranking-heuristic-mvp.md`: 6 exclusions, 5 boosts, 3 penalties, kin always first.
Scores live in memory only. The algorithm lives in the `ContactRankingKit` product of `TestDrivePackage`, with a
copy of Fetch's `Contact` model; the app's list UI is in `TestDrive/ContactRanking`. Open
`TestDriveWorkspace.xcworkspace` (not the project) so the package links.

### `contact-rank` CLI

A command-line way to run the algorithm and see results without the simulator:

```sh
cd TestDrivePackage
swift build
swift test                                                      # package tests, fast
.build/debug/contact-rank check                                 # every fixture expectation
.build/debug/contact-rank rank                                  # fixture contacts, ranked
.build/debug/contact-rank explain "Mom"                         # why one contact scored as it did
.build/debug/contact-rank address-book --audit  --me-last Smith --me-phone 5551234567   # real Mac address book
.build/debug/contact-rank address-book --limit 40 --me-last Smith --me-phone 5551234567
```

Fixtures live in `TestDrivePackage/Fixtures/*.json`; add a contact and an expectation there to pin a real-world
case. `--redact` hides names, `--json` prints machine-readable output, `--lang` picks word-list languages.
