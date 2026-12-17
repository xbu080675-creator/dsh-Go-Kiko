#!/usr/bin/env python3
"""Stage temporary Android/Kiko resources in a disposable checkout.

This is NOT a release sanitizer: original assets elsewhere remain present.
Run before flutter pub get, with ffmpeg and python3-pil installed.
"""
import json
import shutil
from pathlib import Path
import tempfile
import zipfile

from PIL import Image, ImageDraw

from build_whale_pack import build

ROOT = Path(__file__).resolve().parents[2]
APP = ROOT / "app"
RES = APP / "android/app/src/main/res"
PET_ID = "community-whale-girl"
PET = APP / "assets/pets" / PET_ID
ENTRY = "    - assets/pets/community-whale-girl/"

# Original geometric K, independent of upstream whale artwork. Coordinates
# share the adaptive launcher 108 grid. Two diagonal arms meet the stem.
K = [(34, 28), (45, 28), (45, 49), (66, 28), (80, 28),
     (56, 52), (81, 80), (66, 80), (45, 56), (45, 80), (34, 80)]
PALETTES = {
    "ic_launcher": ("#425B91", "#F1F7FF"),
    "ic_launcher_frost": ("#DCEBFA", "#31527D"),
    "ic_launcher_ink": ("#353A46", "#F5F6FC"),
    "ic_launcher_night": ("#242B43", "#AFC9FF"),
}


def launcher_image(size, foreground, round_icon, colors):
    w, h = size
    # Supersample all artwork; existing PNGs supply dimensions only.
    canvas = Image.new("RGBA", (w * 4, h * 4))
    draw = ImageDraw.Draw(canvas)
    sw, sh = canvas.size
    if not foreground:
        if round_icon:
            draw.ellipse((0, 0, sw - 1, sh - 1), fill=colors[0])
        else:
            draw.rounded_rectangle((0, 0, sw - 1, sh - 1),
                                   radius=round(min(sw, sh) * .22), fill=colors[0])
    # Adaptive layer's central 72 units are visible, legacy icons use full tile.
    grid = 108 if foreground else 84
    inset = (108 - grid) / 2
    points = [((x - inset) * sw / grid, (y - inset) * sh / grid) for x, y in K]
    draw.polygon(points, fill=colors[1])
    return canvas.resize(size, Image.Resampling.LANCZOS)


def stage_launcher():
    densities = ("mdpi", "hdpi", "xhdpi", "xxhdpi", "xxxhdpi")
    count = 0
    for density in densities:
        for name, colors in PALETTES.items():
            for suffix in ("", "_round", "_foreground"):
                target = RES / ("mipmap-" + density) / (name + suffix + ".png")
                with Image.open(target) as original:
                    size = original.size
                launcher_image(size, suffix == "_foreground", suffix == "_round", colors).save(target)
                count += 1
    path = "M" + " L".join(f"{x},{y}" for x, y in K) + " Z"
    (RES / "drawable/ic_launcher_monochrome.xml").write_text(
        '<?xml version="1.0" encoding="utf-8"?>\n'
        '<vector xmlns:android="http://schemas.android.com/apk/res/android" '
        'android:width="108dp" android:height="108dp" '
        'android:viewportWidth="108" android:viewportHeight="108">\n'
        f'    <path android:fillColor="#FFFFFFFF" android:pathData="{path}" />\n'
        '</vector>\n', encoding="utf8")
    print(f"Staged {count} launcher PNGs and themed vector")


def stage_pet():
    with tempfile.TemporaryDirectory() as temp:
        archive = Path(temp) / "pet.zip"
        build(archive)
        with zipfile.ZipFile(archive) as z:
            if z.testzip() is not None:
                raise ValueError("corrupt community pet ZIP")
            manifest = json.loads(z.read("pack.json"))
            if manifest["id"] != PET_ID or manifest["license"] != "CC BY-NC-SA 4.0":
                raise ValueError("unexpected pet identity or license")
            sheets = {a["sheet"] for a in manifest["animations"].values()}
            names = {"pack.json", "ATTRIBUTION.md", "source.json", *sheets}
            if set(z.namelist()) != names or len(z.namelist()) != len(names):
                raise ValueError("unexpected ZIP members")
            if any(Path(name).name != name or name in (".", "..") or "\\" in name for name in names):
                raise ValueError("unsafe ZIP member")
            if PET.exists() and set(p.name for p in PET.iterdir()) - names:
                raise ValueError("unexpected existing pet files")
            PET.mkdir(parents=True, exist_ok=True)
            for name in sorted(names):
                (PET / name).write_bytes(z.read(name))
    pubspec = APP / "pubspec.yaml"
    content = pubspec.read_text(encoding="utf8")
    original_entries = [f"    - assets/pets/{pet}/" for pet in ("deepy-whale", "whale-girl", "pink-fish")]
    if any(content.count(entry) != 1 for entry in original_entries):
        raise ValueError("pubspec pet asset anchors changed")
    if ENTRY not in content:
        content = content.replace(original_entries[-1], original_entries[-1] + "\n" + ENTRY)
    pubspec.write_text(content, encoding="utf8")
    print("Staged community pet, source and attribution; retained original built-in pets")


def stage_licenses():
    """Copy unmodified license texts into the actual Flutter asset bundle."""
    for source, name in (("LICENSE", "kiko-agpl.txt"),
                         ("THIRD_PARTY_NOTICES.md", "kiko-third-party-notices.md")):
        shutil.copyfile(ROOT / source, APP / "assets/licenses" / name)
    pubspec = APP / "pubspec.yaml"
    content = pubspec.read_text(encoding="utf8")
    anchor = "    - assets/licenses/streaming-asr-model-APACHE-2.0.txt"
    entries = ["    - assets/licenses/kiko-agpl.txt",
               "    - assets/licenses/kiko-third-party-notices.md"]
    for entry in entries:
        if entry not in content:
            if content.count(anchor) != 1:
                raise ValueError("pubspec license anchor changed")
            content = content.replace(anchor, anchor + "\n" + entry)
    pubspec.write_text(content, encoding="utf8")


if __name__ == "__main__":
    stage_pet()
    stage_launcher()
    stage_licenses()
