#!/usr/bin/env python3
"""Check specific Kiko asset boundaries in the actual APK, not just pubspec.

This is a targeted regression gate, not a complete license audit.
"""
import hashlib
import json
from pathlib import Path
import sys
import zipfile

PREFIX = "assets/flutter_assets/assets/"
UPSTREAM_PETS = ("deepy-whale", "whale-girl", "pink-fish")
# Git blob identities of the original artwork in DSH Go 2.1.0.
# Used only to identify those exact upstream bytes, not as a security digest.
ORIGINALS = {
    "star/star_month1.webp": "63944d1909efa5ff5f23c96012fc578309bc6c76",
    "star/star_whale.webp": "81170878f92ed0afa3a5bb44b9feebda30be2b84",
    "whale/whale_1.png": "f550696ee401433306ef43d9240b36858ad80468",
    "whale/whale_2.png": "851e914c90b2ec87f84e185d9cf03e59ccd07c23",
    "whale/whale_3.png": "7b4bc4a93132af019d4aee4b83371512e0a232a4",
    "whale/whale_4.png": "c06e18349cfb5daa9c66c7ce82f84453ec7df170",
}
PET = "pets/community-whale-girl/"


class KikoAssetError(ValueError):
    pass


def git_blob_id(data: bytes) -> str:
    return hashlib.sha1(f"blob {len(data)}\0".encode("ascii") + data).hexdigest()


def check_kiko_assets(apk: Path, staged: Path | None = None) -> dict:
    with zipfile.ZipFile(apk) as z:
        names = set(z.namelist())
        if PREFIX + "companion/whale-girl.zip" in names:
            raise KikoAssetError("unexpected external companion pack")
        required = set(ORIGINALS) | {
            "whale/whale.json", PET + "pack.json", PET + "ATTRIBUTION.md", PET + "source.json",
            "licenses/kiko-agpl.txt", "licenses/kiko-third-party-notices.md",
        }
        missing = [name for name in required if PREFIX + name not in names]
        if missing:
            raise KikoAssetError("missing Kiko asset: " + ", ".join(sorted(missing)))
        for name, original in ORIGINALS.items():
            if git_blob_id(z.read(PREFIX + name)) != original:
                raise KikoAssetError("unexpected upstream artwork: " + name)
        pet = json.loads(z.read(PREFIX + PET + "pack.json"))
        if pet.get("id") != "community-whale-girl" or pet.get("license") != "CC BY-NC-SA 4.0":
            raise KikoAssetError("wrong community pet identity or license")
        for animation in pet["animations"].values():
            sheet = animation["sheet"]
            if not isinstance(sheet, str) or Path(sheet).name != sheet or PREFIX + PET + sheet not in names:
                raise KikoAssetError("missing or invalid pet sheet")
            required.add(PET + sheet)
        for pet_id in UPSTREAM_PETS:
            folder = f"pets/{pet_id}/"
            path = folder + "pack.json"
            if PREFIX + path not in names:
                raise KikoAssetError("missing upstream pet: " + pet_id)
            required.add(path)
            pack = json.loads(z.read(PREFIX + path))
            if pack.get("id") != pet_id or not pack.get("animations", {}).get("idle"):
                raise KikoAssetError("invalid upstream pet: " + pet_id)
            for animation in pack["animations"].values():
                sheet = animation.get("sheet")
                if not isinstance(sheet, str) or Path(sheet).name != sheet or PREFIX + folder + sheet not in names:
                    raise KikoAssetError("missing or invalid upstream sheet")
                required.add(folder + sheet)
        manifest = json.loads(z.read(PREFIX + "whale/whale.json"))
        if (manifest.get("frameWidth"), manifest.get("frameHeight"), manifest.get("columns")) != (120, 96, 6):
            raise KikoAssetError("activity sprite dimensions changed")
        if [(entry["level"], entry["frames"], entry["frameMs"], entry["image"]) for entry in manifest["levels"]] != [
            (1, 1, 0, "whale_1.png"), (2, 24, 30, "whale_2.png"),
            (3, 24, 20, "whale_3.png"), (4, 36, 20, "whale_4.png"),
        ]:
            raise KikoAssetError("activity animation contract changed")
        if staged is not None:
            for name in required:
                if z.read(PREFIX + name) != (staged / name).read_bytes():
                    raise KikoAssetError("APK does not match staged asset: " + name)
        return {"checkedAssets": sorted(required), "upstreamPets": list(UPSTREAM_PETS),
                "communityPetLicense": pet["license"], "scope": "targeted asset regression only"}


if __name__ == "__main__":
    import argparse
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("apk", type=Path)
    parser.add_argument("--staged", type=Path)
    args = parser.parse_args()
    try:
        print(json.dumps(check_kiko_assets(args.apk, args.staged), ensure_ascii=False, indent=2))
    except (KikoAssetError, OSError, ValueError, KeyError, zipfile.BadZipFile) as exc:
        sys.exit(f"Kiko asset gate: {exc}")
