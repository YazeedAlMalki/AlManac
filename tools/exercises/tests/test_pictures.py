import json
import tempfile
import unittest
from pathlib import Path

from PIL import Image

from almanac_exercises import pictures
from almanac_exercises.build import Row, build_library


def drawing(size=(900, 600), background=(255, 255, 255, 255), ink=(0, 0, 0, 255)):
    image = Image.new("RGBA", size, background)
    image.paste(ink, (100, 100, 200, 500))
    return image


class CompressTests(unittest.TestCase):
    def setUp(self):
        self.dir = tempfile.TemporaryDirectory()
        self.addCleanup(self.dir.cleanup)
        self.out = Path(self.dir.name) / "out.png"

    def saved(self):
        # IHDR: bit depth is byte 24, colour type byte 25 (3 = palette).
        header = self.out.read_bytes()[:26]
        return Image.open(self.out), header[24], header[25]

    def test_black_on_white_becomes_white_lines_on_a_clear_background(self):
        pictures.compress(pictures.line_mask(drawing(), "everkinetic"), self.out)
        image, bits, colour_type = self.saved()
        self.assertEqual((bits, colour_type), (4, 3))
        self.assertEqual(image.size, (512, 341))
        rgba = image.convert("RGBA")
        self.assertEqual(rgba.getpixel((0, 0)), (255, 255, 255, 0))
        self.assertEqual(rgba.getpixel((85, 170)), (255, 255, 255, 255))

    def test_a_drawing_that_is_already_clear_keeps_its_transparency_as_the_lines(self):
        image = drawing(background=(0, 0, 0, 0), ink=(255, 255, 255, 255))
        pictures.compress(pictures.line_mask(image, "open-exercise-art"), self.out)
        rgba = self.saved()[0].convert("RGBA")
        self.assertEqual(rgba.getpixel((0, 0))[3], 0)
        self.assertEqual(rgba.getpixel((85, 170)), (255, 255, 255, 255))

    def test_compressing_again_changes_nothing(self):
        pictures.compress(pictures.line_mask(drawing(), "everkinetic"), self.out)
        first = self.out.read_bytes()
        pictures.compress(pictures.line_mask(Image.open(self.out), "workout-guide"), self.out)
        self.assertEqual(self.out.read_bytes(), first)


class MatchListTests(unittest.TestCase):
    def test_every_match_was_looked_at_and_every_refusal_says_why(self):
        matches = pictures.matches()
        self.assertEqual(len(matches), 164)
        self.assertEqual(len({m["exerciseId"] for m in matches}), 164)
        for match in matches:
            self.assertIn(match["verdict"], ("pass", "fail", "unsure"))
            self.assertEqual(match["verdict"] != "pass", bool(match.get("reason")), match["exerciseId"])

    def test_only_a_pass_ships(self):
        shipped = pictures.approved([
            {"exerciseId": "a", "source": "everkinetic", "file": "dist/png/0001-tension.png", "verdict": "pass"},
            {"exerciseId": "b", "source": "everkinetic", "file": "dist/png/0002-tension.png", "verdict": "unsure"},
            {"exerciseId": "c", "source": "everkinetic", "file": "dist/png/0003-tension.png", "verdict": "fail"}])
        self.assertEqual({k: v["path"] for k, v in shipped.items()}, {"a": "everkinetic/0001-tension.png"})


class LicenceTests(unittest.TestCase):
    def test_only_the_owners_licences_are_allowed(self):
        for licence in ("CC0 1.0", "Public domain", "CC BY 4.0", "CC BY-SA 4.0", "CC BY-ND 4.0"):
            pictures.check_licence({"path": "x.png", "license": licence})
        for licence in ("Unlicense", "CC BY-NC 4.0", "CC BY-NC-SA 4.0", "CC BY-NC-ND 4.0", "MIT", "", None):
            with self.assertRaises(ValueError, msg=str(licence)):
                pictures.check_licence({"path": "x.png", "license": licence})


class LibraryTests(unittest.TestCase):
    def test_a_record_with_no_approved_picture_is_hidden_not_shipped(self):
        rows = [Row("free-exercise-db", i, n, "Biceps", "Dumbbell", graphic="photo.jpg", licence_group="unlicense")
                for i, n in (("kept", "Spider Curl"), ("hidden", "Zottman Curl"))]
        approved = {"kept": {"path": "everkinetic/0001-tension.png"}}
        records, _, _, _, hidden = build_library([], rows, [], approved)
        self.assertEqual([r["exerciseId"] for r in records], ["kept"])
        self.assertEqual(records[0]["insert"]["graphicPath"], "everkinetic/0001-tension.png")
        self.assertEqual([r["exerciseId"] for r in hidden], ["hidden"])


if __name__ == "__main__":
    unittest.main()
