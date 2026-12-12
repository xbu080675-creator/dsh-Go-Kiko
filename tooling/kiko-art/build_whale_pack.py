#!/usr/bin/env python3
"""Convert pinned, separately licensed community animation assets to DSH Go schema 1.
Does not modify the app, original source, upstream mascot IDs or runtime.
"""
import argparse
import hashlib
import json
import math
from pathlib import Path
import subprocess
import tempfile
import urllib.parse
import urllib.request
import zipfile

from PIL import Image

ROOT = Path(__file__).resolve().parent
SOURCE = ROOT / "community-whale" / "source.json"
CREDITS = SOURCE.with_name("ATTRIBUTION.md")
SIZE = 256
MAX_FRAMES = 48
COLS = 8
MAX_SHEET = 8 * 1024 * 1024
MAX_TOTAL = 48 * 1024 * 1024
MAX_DECODED = 16 * 1024 * 1024

def require(ok, msg):
    if not ok:
        raise ValueError(msg)

def download(meta, row, path):
    url = "https://raw.githubusercontent.com/" + meta["repository"] + "/" + meta["commit"] + "/" + urllib.parse.quote(row["path"])
    with urllib.request.urlopen(url, timeout=60) as response:
        data = response.read(row["size"] + 1)
    digest = hashlib.sha1(b"blob " + str(len(data)).encode() + b"\0" + data).hexdigest()
    require(len(data) == row["size"] and digest == row["sha"], "source integrity: " + row["name"])
    path.write_bytes(data)

def extract(source, folder):
    probe = json.loads(subprocess.check_output(["ffprobe", "-v", "error", "-show_streams", "-show_format", "-of", "json", str(source)]))
    video = next(s for s in probe["streams"] if s["codec_type"] == "video")
    decoder = {"vp8": "libvpx", "vp9": "libvpx-vp9"}[video["codec_name"]]
    duration = float(probe["format"]["duration"])
    require(math.isfinite(duration) and 0 < duration <= 60, "invalid animation duration")
    fps = min(12, (MAX_FRAMES - 1) / duration)
    subprocess.run(["ffmpeg", "-v", "error", "-c:v", decoder, "-i", str(source),
                    "-vf", f"fps={fps:.6f},scale={SIZE}:{SIZE}:force_original_aspect_ratio=decrease,format=rgba,pad={SIZE}:{SIZE}:(ow-iw)/2:oh-ih:color=black@0",
                    "-frames:v", str(MAX_FRAMES), "-c:v", "png", "-threads", "1", str(folder / "frame-%04d.png")], check=True)
    frames = []
    for path in sorted(folder.glob("frame-*.png")):
        with Image.open(path) as src:
            im = src.convert("RGBA")
            alpha = im.getchannel("A")
            lo, hi = alpha.getextrema()
            require(lo < 255 and hi > 0, "alpha missing or invisible frame")
            require(all(im.getpixel(p)[3] <= 20 for p in [(0,0),(SIZE-1,0),(0,SIZE-1),(SIZE-1,SIZE-1)]), "opaque corner")
            frames.append(im)
    require(0 < len(frames) <= MAX_FRAMES, "frame count")
    return frames, duration

def build(output):
    meta = json.loads(SOURCE.read_text(encoding="utf8"))
    require(meta["license"] == "CC-BY-NC-SA-4.0", "unexpected license")
    animations = {}
    with tempfile.TemporaryDirectory() as td:
        root = Path(td)
        idle_box = None
        for row in meta["files"]:
            name = row["name"]
            folder = root / name
            folder.mkdir()
            source = folder / "source.webm"
            download(meta, row, source)
            frames, duration = extract(source, folder)
            cols = min(COLS, len(frames))
            rows = math.ceil(len(frames) / cols)
            sheet = Image.new("RGBA", (SIZE * cols, SIZE * rows))
            require(sheet.width <= 4096 and sheet.height <= 4096 and sheet.width * sheet.height * 4 <= MAX_DECODED, "decoded sheet limit")
            for i, frame in enumerate(frames):
                sheet.alpha_composite(frame, ((i % cols) * SIZE, (i // cols) * SIZE))
            if name == "idle":
                idle_box = frames[0].getchannel("A").point(lambda x: 255 if x > 32 else 0).getbbox()
            filename = name + ".png"
            sheet.save(root / filename, optimize=True)
            require((root / filename).stat().st_size <= MAX_SHEET, "compressed sheet limit")
            ms = max(1, round(duration * 1000 / len(frames)))
            animations[name] = {"sheet": filename, "frameW": SIZE, "frameH": SIZE, "cols": cols,
                                "box": {"x":0,"y":0,"w":SIZE,"h":SIZE}, "loop": True,
                                "frames": [{"i": i, "ms": ms} for i in range(len(frames))]}
        require(idle_box is not None, "idle required")
        x0, y0, x1, y1 = idle_box
        require(x1 > x0 and y1 > y0, "idle bounds")
        # Idle alpha establishes the standing baseline and touch region;
        # each source animation preserves its original pose and proportions.
        states = {"idle":["idle"],"thinking":["thinking"],"working":["typing"],"juggling":["typing"],
                  "sweeping":["typing"],"notification":["happy"],"attention":["notification"],
                  "error":["error"],"carrying":["typing"],"sleeping":["idle"],"waking":["idle"]}
        pack = {"schema":1,"id":"community-whale-girl","name":"大肥鱼",
                "author":"上善无形 / ZipZipPipe / PC2005-cloud","license":"CC BY-NC-SA 4.0",
                "source":"https://github.com/PC2005-cloud/dsh-pet","pixelArt":False,"scale":1,
                "canvas":{"w":SIZE,"h":SIZE},"anchor":{"x":(x0+x1)/2,"baseline":y1},
                "contentBox":{"x":x0,"y":y0,"w":x1-x0,"h":y1-y0},
                "animations":animations,"states":states}
        require(all(n in animations for names in states.values() for n in names), "state mapping")
        (root / "pack.json").write_text(json.dumps(pack, ensure_ascii=False, indent=2), encoding="utf8")
        names = [a["sheet"] for a in animations.values()]
        require(sum((root/n).stat().st_size for n in names) <= MAX_TOTAL, "total sheets")
        output.parent.mkdir(parents=True, exist_ok=True)
        with zipfile.ZipFile(output, "w", zipfile.ZIP_DEFLATED) as z:
            for name in ["pack.json", *names]:
                z.write(root/name, name)
            z.write(CREDITS, "ATTRIBUTION.md")
            z.write(SOURCE, "source.json")
        require(output.stat().st_size <= 64 * 1024 * 1024, "archive limit")
        print(f"{output}: {len(animations)} original animations, {output.stat().st_size} bytes")

if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("output", type=Path)
    build(parser.parse_args().output)
