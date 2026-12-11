# GTA Town public creator JSON data

Source: https://gtatown.com/creators/data

Files used:
- https://gtatown.com/creators/data/missions.json
- https://gtatown.com/creators/data/vehicles.json
- https://gtatown.com/creators/data/weapons.json

Each downloaded public JSON feed explicitly declares `licence: CC BY 4.0`,
`licenceUrl: https://creativecommons.org/licenses/by/4.0/`, and
`attribution: Source: gtatown.com`. The creator downloads page also explicitly
permits use in apps, spreadsheets and websites under CC BY 4.0.

Attribution: **Source: gtatown.com**

License: https://creativecommons.org/licenses/by/4.0/

Changes: field normalization, unique source IDs, optional `Side:` mission
classification, preservation of unknown values, stat-scale labels and import
metadata. Statistics are published source claims, not independently measured.
No endorsement is implied. Snapshots, dates and raw input SHA-256 values are in
`assets/data/town_manifest.json`.

## Scope of permission

GTA Town separately describes a key-based, revocable licensed export at
https://gtatown.com/licence/data and `/api/v1/licensed/vehicles.json`.
That is a different endpoint and payload (including referral attribution HTML).
This project does not use that service, any licence key, its exported payloads,
or its private-license permission. The imported public files carry their own
explicit CC BY 4.0 declarations. Only those public-feed fields are used;
article text and Rockstar imagery outside the feed are not copied.
