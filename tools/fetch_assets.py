#!/usr/bin/env python3
"""Download CC0 PBR textures from Poly Haven for BLACK WATER.
Run from anywhere:  python3 tools/fetch_assets.py   (writes into the project root).
Powered by Poly Haven."""
import json, os, sys, urllib.request, zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

API = "https://api.polyhaven.com"
# role: search phrases, tried in order
ROLES = {
    "adobe_wall": ["mud brick", "adobe", "clay wall", "mud wall"],
    "plaster": ["plaster worn", "plaster damaged", "plaster"],
    "old_brick": ["brick old", "brick worn", "brick"],
    "sand_ground": ["sand ground", "sand"],
    "dry_earth": ["dry mud", "dirt dry", "dirt"],
    "stone_wall": ["stone wall", "rock wall"],
    "cobble_path": ["cobblestone", "stone floor", "paving"],
    "aged_wood": ["wood weathered", "wood old", "planks"],
    "door_wood": ["door", "wood worn", "planks old"],
    "bath_tile": ["tiles old", "tiles worn", "tiles"],
}
MAPS = {"Diffuse": "albedo", "nor_gl": "normal", "Rough": "roughness"}


def get(url):
    request = urllib.request.Request(url, headers={"User-Agent": "BlackWaterGame/1.0"})
    with urllib.request.urlopen(request, timeout=60) as reply:
        return reply.read()


def pick(assets, phrases, used):
    for phrase in phrases:
        found = []
        for key, info in assets.items():
            text = " ".join([key, info.get("name", "")] + info.get("tags", []) + info.get("categories", [])).lower()
            if key not in used and all(word in text for word in phrase.split()):
                found.append((info.get("download_count", 0), key))
        if found:
            return max(found)[1]
    return None


def main():
    os.chdir(ROOT)
    if not Path("project.godot").exists():
        sys.exit("project.godot not found next to tools/")
    Path("build").mkdir(exist_ok=True)
    assets = json.loads(get(API + "/assets?t=textures"))
    used, failed = set(), []
    credits = ["# Asset credits", "", "Textures from Poly Haven (CC0). Powered by Poly Haven.", ""]
    for role, phrases in ROLES.items():
        key = pick(assets, phrases, used)
        if not key:
            failed.append(role)
            continue
        used.add(key)
        folder = Path("assets/textures") / role
        folder.mkdir(parents=True, exist_ok=True)
        try:
            files = json.loads(get(f"{API}/files/{key}"))
            for source, name in MAPS.items():
                target = folder / f"{name}.jpg"
                if not target.exists():
                    data = get(files[source]["1k"]["jpg"]["url"])
                    target.write_bytes(data)
            credits.append(f"- {role}: {key}, https://polyhaven.com/a/{key}, CC0")
            print("OK  ", role, "<-", key)
        except Exception as error:
            failed.append(role)
            print("FAIL", role, error)
    Path("ASSET_CREDITS.md").write_text("\n".join(credits) + "\n", encoding="utf-8")
    with zipfile.ZipFile("build/black_water_assets.zip", "w") as bundle:
        for path in Path("assets/textures").rglob("*.jpg"):
            bundle.write(path)
        bundle.write("ASSET_CREDITS.md")
    size = Path("build/black_water_assets.zip").stat().st_size / 1e6
    print(f"\nbuild/black_water_assets.zip ready ({size:.1f} MB)")
    if failed:
        print("Not downloaded:", ", ".join(failed))


if __name__ == "__main__":
    main()
