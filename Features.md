# Features

## Contact Ranking (REF-174)

On-device heuristic that drops bad contacts and puts likely-real relationships first, ported from
`contact-sync-ranking-heuristic-mvp.md`: 6 exclusions, 5 boosts, 3 penalties, kin always first.
Scores live in memory only. Code is in `TestDrive/ContactRanking`, with a copy of Fetch's `Contact` model.
