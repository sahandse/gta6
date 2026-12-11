# Game media and map provenance

## Official Leonida poster

Publisher page: https://www.rockstargames.com/VI/media/artwork-wallpapers

Observed public download: https://media-rockstargames-com.akamaized.net/VI/downloads/artwork_wallpapers/Leonida_Map_Poster_Printable.zip

The original `Leonida_Map_Poster_Printable.jpg` (5775×7900, CMYK) was downloaded from that exact published link. It was color-managed through its embedded ICC profile into sRGB, resized and WebP encoded. No geography, labels, icons or names were generated or reinterpreted. Its source hash and dimensions are in `assets/map/game_map_metadata.json`.

The poster is **© Rockstar Games / Take-Two Interactive**, not CC BY. It is shown as the official public poster in this unofficial, non-commercial development companion. It has its own coordinate frame; community POIs are never guessed onto it.

## Official character and regional artwork

The thirteen assets in `assets/official/` were downloaded from image URLs actually present in Rockstar's public media page. The manifest preserves each original image URL, publisher page, caption and SHA-256. Shared Jason/Lucia artwork is labelled with both names; it is not an invented individual portrait. Copyright remains Rockstar Games / Take-Two Interactive.

## Community-published map data, pins and captures

Source: https://github.com/fbritoferreira/gta6

Pinned revision, exclusions and input/output checksums are recorded in `assets/data/game_map_manifest.json`. Original data and rendered cartographic tiles are CC BY 4.0 with credit to Open GTA 6 Map (fbritoferreira and contributors). Pin glyphs using Lucide retain ISC; see `OPEN_GTA_MAP_CC_BY.txt` and `OPEN_GTA_MAP_ICONS_ISC.txt`.

Source-linked in-game screenshots are game media, **not covered by the data licence**. Their rights remain with Rockstar/Take-Two and the relevant capture contributors. The screenshots were resized without inventing missing detail and packed into contact sheets; each record preserves the original URL, raw-image hash and exact sheet rectangle. Roster matches use exact normalized model names (optionally removing the explicitly supplied manufacturer prefix), never a visual guess or a generic category image. A linked source screenshot does not constitute independent verification of every name or coordinate.

Rockstar's public policy: https://support.rockstargames.com/articles/7bNaeoMFTV0iUDGhStTXvz/policy-on-posting-copyrighted-rockstar-games-material

That policy discusses occasional, non-commercial fan use and retained takedown rights. Neither this repository nor the CC BY dataset grants a blanket commercial licence to game media. No image is represented as freely licensed merely because its metadata is open data. Store publication and release signing have not been performed.
