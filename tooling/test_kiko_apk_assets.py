import json
from pathlib import Path
import tempfile
import unittest
from unittest import mock
import zipfile

from check_kiko_apk_assets import (
    KikoAssetError, UPSTREAM_PETS, ORIGINALS, PET, PREFIX, check_kiko_assets, git_blob_id,
)


class KikoAssetTest(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.apk = self.root / "app.apk"
        self.assets = {name: b"replacement:" + name.encode() for name in ORIGINALS}
        self.assets.update({
            PET + "pack.json": json.dumps({"id": "community-whale-girl", "license": "CC BY-NC-SA 4.0",
                                          "animations": {"idle": {"sheet": "idle.png"}}}).encode(),
            PET + "ATTRIBUTION.md": b"attribution",
            "licenses/kiko-agpl.txt": b"license",
            "licenses/kiko-third-party-notices.md": b"notices",
            PET + "source.json": b"{}",
            PET + "idle.png": b"sheet",
            "whale/whale.json": json.dumps({
                "frameWidth": 120, "frameHeight": 96, "columns": 6,
                "levels": [{"level": level, "frames": frames, "frameMs": ms, "image": f"whale_{level}.png"}
                           for level, frames, ms in [(1, 1, 0), (2, 24, 30), (3, 24, 20), (4, 36, 20)]],
            }).encode(),
        })

        for pet in UPSTREAM_PETS:
            self.assets[f"pets/{pet}/pack.json"] = json.dumps({
                "id": pet, "animations": {"idle": {"sheet": "idle.png"}}}).encode()
            self.assets[f"pets/{pet}/idle.png"] = b"sprite"
        patcher = mock.patch.dict(ORIGINALS, {key: git_blob_id(self.assets[key]) for key in ORIGINALS})
        patcher.start()
        self.addCleanup(patcher.stop)

    def write(self):
        with zipfile.ZipFile(self.apk, "w") as z:
            for name, data in self.assets.items():
                z.writestr(PREFIX + name, data)

    def test_replacements_and_attribution(self):
        self.write()
        self.assertIn(PET + "idle.png", check_kiko_assets(self.apk)["checkedAssets"])

    def test_reject_missing_sheet(self):
        del self.assets["pets/deepy-whale/idle.png"]
        self.write()
        with self.assertRaisesRegex(KikoAssetError, "upstream sheet"):
            check_kiko_assets(self.apk)

    def test_reject_replaced_art(self):
        self.assets["whale/whale_1.png"] = b"changed"
        self.write()
        with self.assertRaisesRegex(KikoAssetError, "unexpected upstream"):
            check_kiko_assets(self.apk)

    def test_reject_missing_attribution(self):
        del self.assets[PET + "ATTRIBUTION.md"]
        self.write()
        with self.assertRaisesRegex(KikoAssetError, "missing Kiko asset"):
            check_kiko_assets(self.apk)

    def test_compare_with_staged_bytes(self):
        self.write()
        staged = self.root / "staged"
        for name, data in self.assets.items():
            path = staged / name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_bytes(data)
        check_kiko_assets(self.apk, staged)
        (staged / "whale/whale_1.png").write_bytes(b"wrong")
        with self.assertRaisesRegex(KikoAssetError, "does not match"):
            check_kiko_assets(self.apk, staged)


if __name__ == "__main__":
    unittest.main()
