#!/usr/bin/env python3
"""CC0 furniture and prop models from Poly Haven.
Run from anywhere:  python3 tools/fetch_models.py   (writes into the project root)."""
import json, os, sys, zipfile
from pathlib import Path
from fetch_assets import API, get, pick

ROOT = Path(__file__).resolve().parent.parent

ROLES = {"table": ["wooden table"], "chair": ["wooden chair", "chair"], "cabinet": ["cabinet", "shelves"],
         "vase": ["ceramic vase", "vase"], "pot": ["clay pot", "pot"], "lantern": ["lantern"],
         "barrel": ["barrel"], "crate": ["crate"], "chest": ["chest"], "teapot": ["teapot", "kettle"],
         "books": ["book"], "dead_tree": ["dead tree", "tree stump"], "shrub": ["shrub"]}

def main():
    os.chdir(ROOT)
    if not Path("project.godot").exists():
        sys.exit("project.godot not found next to tools/")
    Path("build").mkdir(exist_ok=True)
    assets = json.loads(get(API + "/assets?t=models"))
    used, parts, size = set(), 1, 0
    bundle = zipfile.ZipFile("build/black_water_models_1.zip", "w", zipfile.ZIP_DEFLATED)
    for role, phrases in ROLES.items():
        key = pick(assets, phrases, used)
        if not key:
            print("none", role)
            continue
        used.add(key)
        try:
            entry = json.loads(get(f"{API}/files/{key}"))["gltf"]["1k"]["gltf"]
            folder = Path("assets/models") / role
            wanted = {"model.gltf": entry, **entry.get("include", {})}
            saved = []
            for name, info in wanted.items():
                target = folder / name
                target.parent.mkdir(parents=True, exist_ok=True)
                target.write_bytes(get(info["url"]))
                saved.append(target)
            (folder / "CREDIT.txt").write_text(f"{key} https://polyhaven.com/a/{key} CC0\n")
            saved.append(folder / "CREDIT.txt")
            added = sum(p.stat().st_size for p in saved)
            if size + added > 25e6 and size:
                bundle.close()
                parts, size = parts + 1, 0
                bundle = zipfile.ZipFile(f"build/black_water_models_{parts}.zip", "w", zipfile.ZIP_DEFLATED)
            for p in saved:
                bundle.write(p)
            size += added
            print("OK  ", role, "<-", key)
        except Exception as error:
            print("FAIL", role, error)
    bundle.close()
    print(f"Done: {parts} zip file(s) build/black_water_models_*.zip")

if __name__ == "__main__":
    main()
