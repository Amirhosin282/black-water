# Asset credits — BLACK WATER (آب سیاه)

Every external asset in this project is public-domain / CC0 or SIL Open Font License.
All in-game geometry (buildings, terrain, arches, basin, props built in code) is original work.

## Textures — Poly Haven, CC0
Downloaded with `tools/fetch_assets.py` into `assets/textures/<role>/` (albedo, normal, roughness JPG, 1k).

| Role in game | Poly Haven asset | URL | License | Modifications |
|---|---|---|---|---|
| adobe_wall | patterned_clay_plaster | https://polyhaven.com/a/patterned_clay_plaster | CC0 | tinted in material, triplanar mapped |
| plaster | concrete_floor_worn_001 | https://polyhaven.com/a/concrete_floor_worn_001 | CC0 | tinted in material |
| old_brick | medieval_blocks_03 | https://polyhaven.com/a/medieval_blocks_03 | CC0 | tinted in material |
| sand_ground | coast_sand_rocks_02 | https://polyhaven.com/a/coast_sand_rocks_02 | CC0 | tinted in material |
| dry_earth | brown_mud_dry | https://polyhaven.com/a/brown_mud_dry | CC0 | tinted in material |
| stone_wall | rock_face_03 | https://polyhaven.com/a/rock_face_03 | CC0 | tinted in material |
| cobble_path | cobblestone_floor_04 | https://polyhaven.com/a/cobblestone_floor_04 | CC0 | tinted in material |
| aged_wood | weathered_brown_planks | https://polyhaven.com/a/weathered_brown_planks | CC0 | tinted in material |
| door_wood | brown_mud_leaves_01 | https://polyhaven.com/a/brown_mud_leaves_01 | CC0 | tinted in material |
| bath_tile | roof_09 | https://polyhaven.com/a/roof_09 | CC0 | tinted in material |

## 3D models — Poly Haven, CC0
Downloaded with `tools/fetch_models.py` into `assets/models/<role>/` (glTF 1k + textures, `CREDIT.txt` in each folder).
The auto-fetcher assigned some models to the wrong folder; each folder's `CREDIT.txt` names the real asset:

| Folder role | Actual Poly Haven asset | URL | License | Notes |
|---|---|---|---|---|
| table | wooden_table_02 | https://polyhaven.com/a/wooden_table_02 | CC0 | used in houses and the hall |
| chair | modern_arm_chair_01 | https://polyhaven.com/a/modern_arm_chair_01 | CC0 | used in houses |
| cabinet | GothicCabinet_01 | https://polyhaven.com/a/GothicCabinet_01 | CC0 | used in houses |
| chest | wooden_crate_01 | https://polyhaven.com/a/wooden_crate_01 | CC0 | used as crate |
| crate | treasure_chest | https://polyhaven.com/a/treasure_chest | CC0 | used as chest |
| barrel | Barrel_01 | https://polyhaven.com/a/Barrel_01 | CC0 | used in alleys / storage |
| pot | ceramic_vase_02 | https://polyhaven.com/a/ceramic_vase_02 | CC0 | used as clay pots |
| vase | antique_ceramic_vase_01 | https://polyhaven.com/a/antique_ceramic_vase_01 | CC0 | used as vases |
| teapot | vintage_electric_kettle | https://polyhaven.com/a/vintage_electric_kettle | CC0 | small tabletop prop |
| lantern | Lantern_01 | https://polyhaven.com/a/Lantern_01 | CC0 | used as hanging lanterns |
| dead_tree | dead_tree_trunk_02 | https://polyhaven.com/a/dead_tree_trunk_02 | CC0 | used in the ruin / courtyard |
| shrub | grass_medium_01 | https://polyhaven.com/a/grass_medium_01 | CC0 | dry tufts in the alleys |

## Audio — original, CC0
All files in `assets/audio/` were synthesized for this project by `tools/gen_audio.py`
(procedural noise, oscillators, filtering and FFT reverb, rendered to OGG Vorbis with ffmpeg).
No external recordings are used. List of files and intended uses: `assets/audio/audio_manifest.md`.

## UI icons — original, CC0
All 18 item/notebook icons in `assets/ui/icons/*.png` were drawn for this project by `tools/gen_icons.py` (PIL).

## Fonts — SIL Open Font License 1.1
- Noto Naskh Arabic (Regular) — https://fonts.google.com/noto/specimen/Noto+Naskh+Arabic — OFL 1.1 — used for all Persian UI.
- Noto Sans (Regular) — https://fonts.google.com/noto/specimen/Noto+Sans — OFL 1.1 — used for Latin text (title, clock, key caps).
- Noto Sans Arabic (Regular) — present in `assets/fonts/`, currently unused.

## Engine
Godot 4.7.2 (MIT license) — https://godotengine.org
