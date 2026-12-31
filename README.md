# 🌑 BLACK WATER — آب سیاه

![Godot](https://img.shields.io/badge/Godot-4.7.2-478cbf?logo=godotengine&logoColor=white)
![Platform](https://img.shields.io/badge/Platform-Linux%20%7C%20Windows-lightgrey)
![Status](https://img.shields.io/badge/Status-work%20in%20progress-orange)
<a href="LICENSE.md"> <img src="https://img.shields.io/badge/License-MIT-yellow.svg" alt="MIT License"> </a>

A first-person psychological-horror exploration game set in **Saraban**, an abandoned desert village on the edge of the Iranian plateau. Younes comes back after years to settle his grandfather Rahman's belongings — and finds that the old qanat, the closed bathhouse and the sound of water at night are keeping a secret the village has been carrying for generations.

> 🗣 **Persian version of this README:** [README_FA.md](README_FA.md)

---

## ✨ Features

- 🏚 **Open desert village of Saraban** — winding alleys, courtyard houses with real furnished interiors, windcatchers (badgirs), covered passages (sabaat), a working water channel and cobbled lanes
- 🕌 **The grand mosque** — a 10 m tiled pishtaq portal, two minarets, a big **golden onion dome** (tiled drum with 16 lit windows, 16 gold ribs, ball/spike/crescent finial) that reads from the whole lane, and a domed shabestan with a forest of columns; it is the one warm, always-lit place in the village, and the **adhan** sounds from its minarets four times a game day (05:30, 12:00, 16:36, 19:09)
- 🕋 **The mihrab** — a deep tiled niche on the qibla wall: girih-tile frame and arch, gold trim and engaged columns with gold capitals, a five-tier muqarnas hood, a glowing calligraphy band, a marble-mosaic dado, a hanging lantern, the minbar and a Quran stand
- 🛁 **The silent bathhouse** — down the eastern side alley behind a tiled arch and a pair of studded wooden leaves that swing open on their hinges: changing room, warm corridor, main bathing room with the central pool and the **three-jug puzzle** (Day / Night / Nameless), maintenance room with the old boiler
- 🕳 **The endless qanat** — a long stone tunnel built leg by leg (floor, plinths, walls, arched ceiling, ribs) with a continuous water channel between two stone curbs, that bends, narrows and echoes; memories, whispers and a fissure with cold light behind it. You climb down through a wellhead in the locked shed: stone curb, windlass with rope and bucket, and a hinged plank hatch that tips back when you open it
- 🌑 **Black Water** — the vast underground chamber with a pool that has no ordinary reflection
- 🪣 **Rahman's howz dries up** — the first time you look into the courtyard pool the water pulls away and is gone, leaving a cracked mud bed behind
- 🛏 **The upper room** — the bed wears a woven gingham blanket and pillow (CC0 fabric scan); the rusty key lies on the hall table next to Rahman's notebook
- 🌙 **A living clock and darkness** — the village lives on a 24 h clock: real darkness at night, a dusty brown day from 05:30 to 19:00, a moon that dims into a sun, and a torch the night leans on
- 👵 **Bi Bi Sakineh** — a scanned, chador-wearing old woman who sits in the mosque by day (10:00–20:00), sits in her house in the evening, and sleeps there at night; her door does not open while she sleeps («بی‌بی الان خوابه»)
- 👶 **The child of the water** — seen as a baby in a qondāq (swaddling cloth) lying on the wet floor of the bathhouse, and in two jumpscares: the bathhouse reflection event and the moment you step out of the mosque
- 🎭 **Realistic characters** — scanned Rocketbox avatars (MIT) with wet-black and aged-chador materials, glowing eyes and a baked seated pose, casting real shadows
- 📖 **Five connected chapters & four endings** — *Silence*, *Return of Water*, *Liberation* and the secret *Heir*, gated by documents, trust, mercy, knowledge and the two secondary valves
- 🎒 **Notebook & inventory** (`Tab`) — every document, letter, recording and picked-up item with icons and descriptions
- 🖃 **Persian RTL UI** — main menu, pause, settings, controls, about, objective tracker, document reader, ending screen
- 🔊 **Original soundscape** — procedural wind, night ambience, surface-dependent footsteps, doors, water, bathhouse and qanat beds, supernatural cues, a demonic jumpscare scream, the call to prayer, a random haunting layer and dark menu/ending music (50 OGG files: 49 synthesized in-house + one CC0 adhan recording)
- 💾 **Save & settings** — progress in `user://save.cfg`, settings in `user://settings.cfg`
- 🖥 **Modest hardware** — GL Compatibility renderer, target Core i3 + 8 GB RAM + integrated GPU

---

## ⚠️ Status — work in progress

> This is an **early snapshot**, not the final version.
> The game runs end-to-end (all four levels + full story path are smoke-tested) but there is still a lot left to build and polish: more environment detail, better character and prop models, audio and lighting passes, extra map areas, localisation, and export builds (Linux / Windows).
> The git history was just started so the project can evolve through commits.

---

## 🎨 Vibe-coding note

**BLACK WATER is a vibe-coded game.** The whole project was created by describing the vision — atmosphere, architecture, story, mechanics — to an AI coding agent (and iterating on it in plain language), instead of hand-writing every line.
The code is therefore functional and tested, but the structure reflects that process: most of the world is generated in GDScript at runtime, and the game was built level by level while play-testing along the way.
Treat it as a creative, iterative project — not a polished studio pipeline.

---

## 📁 Project Structure

```
├── scenes/
│   └── main.tscn              # The only scene: a Node3D with main.gd
├── scripts/
│   ├── main.gd                # Boot, environment, player, RTL UI, menus, notebook, settings
│   ├── world.gd               # Story state, levels, save/load, endings, Sakineh, final decision
│   ├── audio.gd               # Audio manager (ambient loops, 3D one-shots, music)
│   ├── player.gd              # First-person controller, head-bob, surface footsteps
│   ├── flashlight.gd          # Hand torch (L)
│   ├── interactable.gd        # Interactable base class
│   └── world/
│       ├── village.gd         # Saraban: terrain, lanes, houses, Rahman's mansion, well
│       ├── hammam.gd          # Bathhouse rooms + three-jug puzzle
│       ├── qanat.gd           # Endless qanat tunnel
│       ├── black_water.gd     # Black Water chamber
│       ├── kit.gd             # Materials, geometry, water shaders, model loader
│       ├── props.gd           # Items, Bi Bi Sakineh (standing / seated), the jinn and the swaddled child
│       └── night.gd           # Night/day sky shader (moon, stars, dusty haze)
├── assets/
│   ├── audio/                 # 50 OGG sounds + manifest (49 synthesized, 1 CC0 adhan)
│   ├── characters/            # Rocketbox avatars (MIT) converted to glTF: Sakineh standing + seated, the jinn
│   ├── fonts/                 # Noto Naskh Arabic, Noto Sans, Noto Sans Arabic (SIL OFL)
│   ├── models/                # Poly Haven glTF props (CC0)
│   ├── textures/              # Poly Haven PBR texture sets (CC0)
│   └── ui/icons/              # 18 hand-drawn item icons
├── screenshots/               # Screenshots from the running game
├── tools/
│   ├── gen_audio.py           # Synthesizes the whole sound set (numpy + ffmpeg)
│   ├── gen_icons.py           # Draws the item icons (PIL)
│   ├── fetch_assets.py        # Downloads CC0 textures from Poly Haven
│   └── fetch_models.py        # Downloads CC0 glTF models from Poly Haven
├── export_presets.cfg         # Linux / Windows export presets (for later builds)
├── project.godot              # Godot 4.7.2 project file
├── ASSET_CREDITS.md           # Every external asset, its source and license
└── LICENSE.md                 # MIT
```

---

## ⚙️ Requirements

- **Godot 4.7.2** (standard build, GL Compatibility renderer) — [godotengine.org](https://godotengine.org)
- Linux or Windows · a keyboard + mouse
- No Python needed to play (Python 3 + `numpy` + `ffmpeg` are only required if you want to regenerate audio or icons)

---

## 🚀 How to Run

1. Open **Godot 4.7.2**, import this folder (`project.godot`) and press **Play**
2. Or from the terminal:

```bash
godot --path .            # run the game from source
godot -e --path .         # open it in the editor
```

If the mouse does not turn the camera on a Wayland desktop:

```bash
godot --display-driver x11 --path .
```

On first launch Godot imports the assets (a few seconds). The deleted `.godot/` cache is regenerated automatically.

---

## 🎮 Controls

| Action | Key |
|---|---|
| Move | `W A S D` |
| Look | Mouse |
| Interact | `E` |
| Run | `Shift` |
| Notebook & inventory | `Tab` |
| Pause menu | `Esc` |
| Flashlight | `L` |
| Fullscreen | `F12` |
| Debug overlay | `F3` |

---

## 📖 Story Structure

| # | Chapter | What happens |
|---|---|---|
| 1 | **The Return** | Find grandfather Rahman's house, read his first notebook — the dry basin starts to sound of water. |
| 2 | **The Village That Does Not Speak** | Find Bi Bi Sakineh in the mosque by day (10:00–20:00) — she gives you the address of her house. Bring her the family photograph, Maryam's tape and the rusty key to earn her trust; at night her door stays shut while she sleeps. |
| 3 | **The Silent Bathhouse** | The bathhouse door is down the eastern side alley. Solve the three-jug puzzle (Day / Night / Nameless) → the second notebook + the reflection event. |
| 4 | **The Endless Qanat** | Follow the tunnel: Maryam's second tape, Sakineh's confession, the echo in the fissure. |
| 5 | **Black Water** | The final notebook, Maryam's letter, the two secondary valves and the decision. |

**Endings**

- 🕯 **Silence** — leave the valve untouched and walk away.
- 🌊 **Return of Water** — open the main valve.
- 🕊 **Liberation** — rebuild the old qanat route (trust, mercy, knowledge and both secondary valves).
- 📓 **Heir** — take the key and stay (all major documents and evidence).

---

## 🛠 Developer Flags

```bash
godot --headless --path . -- --smoke-levels          # builds all four levels
godot --headless --path . -- --smoke-story           # plays the whole story path to the «Liberation» ending
godot --headless --path . -- --overlap-audit         # checks every prop, figure and interactable for overlaps
godot --path . --resolution 1280x720 -- --shots <dir>      # screenshots of every level
godot --path . --resolution 1280x720 -- --shots-day <dir>  # daytime shots: the mosque, Sakineh, her house, her sleep
godot --path . --resolution 1280x720 -- --ui-shots <dir>   # screenshots of every UI panel
godot --path . --resolution 960x540 -- --qanat-diag <dir>  # 16 lit walk-throughs + a top view of the qanat tunnel
```

`--overlap-audit` walks the scene of every level and reports any prop, character or interactable that sits
inside a wall, inside another prop or inside the ground (oriented-box separation test), plus a centreline check
for the swept qanat corridor. The current build reports **0 issues**.

Regenerate assets:

```bash
python3 tools/gen_audio.py          # all 48 OGG sounds (needs numpy + ffmpeg)
python3 tools/gen_audio.py music    # only the music
python3 tools/gen_audio.py extra    # only the extra horror cues
python3 tools/gen_icons.py          # 18 inventory icons (needs PIL)
python3 tools/fetch_assets.py       # CC0 textures from Poly Haven
python3 tools/fetch_models.py       # CC0 models from Poly Haven
```

---

## 🧾 Credits

- **Developer:** Amirhossein Asadpour — [github.com/Amirhosin282](https://github.com/Amirhosin282)
- **Engine:** [Godot Engine](https://godotengine.org) 4.7.2 (MIT)
- **Textures & 3D models:** [Poly Haven](https://polyhaven.com) (CC0)
- **Character avatars:** [Microsoft Rocketbox](https://github.com/microsoft/Microsoft-Rocketbox) (MIT) — converted to glTF, re-posed and re-textured
- **Call to prayer:** "The Adhan — Muslim Call of Prayer" by Aaqib Azeez, Wikimedia Commons (CC0)
- **Fonts:** Noto Naskh Arabic, Noto Sans, Noto Sans Arabic (SIL Open Font License 1.1)
- **Audio & icons:** synthesized / drawn in-house for this project (CC0), except the adhan

Full per-asset list with links and modifications: [ASSET_CREDITS.md](ASSET_CREDITS.md)

---

## 🔖 Versions

➡️ [See all releases](https://github.com/Amirhosin282/BlackWater/releases)

| Version | Notes |
|---|---|
| 1.0 – 1.5 | Original prototype: procedural village, four levels, story skeleton |
| 2.0 (WIP) | Full rewrite: new menus, notebook + inventory, bathhouse, qanat, black chamber, audio set, icons, lanes, shaders |
| 2.1 (WIP) | Polish pass: darkness and lighting by the clock, grand mosque + adhan, bathhouse moved to the side alley, swept qanat, Rocketbox characters, seated Sakineh, night-locked door, swaddled child, demonic jumpscares, overlap audit |
| 2.2 (WIP) | Qanat rebuilt as a solid stone corridor with a continuous water channel; golden onion dome; rebuilt tiled mihrab with muqarnas hood and mosaic dado; studded double doors on the bathhouse; qanat wellhead with windlass and hinged hatch; howz drains to cracked mud; key moved to the table beside the notebook; woven blanket on the bed; girih tilework shader; CC0 fabric and mosaic textures |

---

## 📸 Screenshots

| | |
|---|---|
| ![Saraban](screenshots/village.jpg) | ![Bathhouse](screenshots/bathhouse.jpg) |
| **Saraban at night** | **The silent bathhouse** |
| ![Qanat](screenshots/qanat.jpg) | ![Black Water](screenshots/black-water.jpg) |
| **The endless qanat** | **Black Water chamber** |
| ![Menu](screenshots/main-menu.jpg) | ![Notebook](screenshots/notebook.jpg) |
| **Main menu** | **Notebook & inventory** |

![Footer](https://capsule-render.vercel.app/api?type=waving&color=gradient&height=80&section=footer&fontSize=30)
