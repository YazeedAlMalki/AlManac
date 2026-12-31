"""The exercise pictures: which drawings ship, how they are compressed, and the
licence record that ships with each one.

The owner's rule (2026-12-31): a picture may ship only under CC0 / public
domain, CC BY, CC BY-SA or CC BY-ND. Everkinetic comes first, then Open
Exercise Art. Every match in `picture-matches.json` was looked at beside the
photo it replaces; only a "pass" ships, and an exercise without one is hidden.

A CC BY-ND picture may not be cropped, recoloured or redrawn, so it must not go
through `compress`.
"""

from __future__ import annotations

import json
from pathlib import Path

EVERKINETIC_COMMIT = "446bb9a3d0c3beb6b84f7c9d77dfc8af707a2ab6"
OPEN_EXERCISE_ART_COMMIT = "8d996e27802000873ac6d51f052a6e68a3033e5e"
MATCHES = Path(__file__).resolve().parents[1] / "picture-matches.json"

ALLOWED_LICENCES = ("CC0", "Public domain", "CC BY", "CC BY-SA", "CC BY-ND")
CC_BY_SA_4 = {"license": "CC BY-SA 4.0", "licenseUrl": "https://creativecommons.org/licenses/by-sa/4.0/"}
SOURCES = {
    "everkinetic": {
        "commit": EVERKINETIC_COMMIT, "repo": "https://github.com/everkinetic/data",
        "author": "Greg Priday (Everkinetic)",
        "changes": "Scaled to fit 512 × 512 pixels, white background removed, lines recoloured from "
                   "black to white, and compressed to 16 levels of transparency by Almanac."},
    "open-exercise-art": {
        "commit": OPEN_EXERCISE_ART_COMMIT, "repo": "https://github.com/AlexMollard/Open-Exercise-Art",
        "author": "Alex Mollard (Open Exercise Art)",
        "changes": "Scaled to fit 512 × 512 pixels and compressed to 16 levels of transparency by Almanac."},
}
WORKOUT_GUIDE = "workout-guide"
SIDE = 512
MAX_FILE_BYTES = 30_000
MAX_TOTAL_BYTES = 6_000_000


def matches() -> list[dict]:
    return json.loads(MATCHES.read_text())


def approved(matches: list[dict]) -> dict[str, dict]:
    """Exercise id → its picture, for the matches that passed the check by eye."""
    return {m["exerciseId"]: {**m, "path": f"{m['source']}/{Path(m['file']).name}"}
            for m in matches if m["verdict"] == "pass"}


def check_licence(picture: dict) -> None:
    """Raises unless the picture's own licence is one the owner allows. The
    version number is dropped first, so "CC BY-NC" cannot pass as "CC BY"."""
    name = (picture.get("license") or "").strip()
    family, _, version = name.rpartition(" ")
    if name not in ALLOWED_LICENCES and not (
            family in ALLOWED_LICENCES and version.replace(".", "").isdigit()):
        raise ValueError(f"BUILD FAILURE: picture '{picture.get('path')}' has licence '{name}', "
                         f"which is not one of {', '.join(ALLOWED_LICENCES)}.")


def line_mask(image, source: str):
    """The drawing's lines as a grey image: 0 is clear, 255 is a full line.
    Everkinetic draws in black on white; the others draw on a clear background."""
    from PIL import Image, ImageOps

    rgba = image.convert("RGBA")
    if source != "everkinetic":
        return rgba.getchannel("A")
    page = Image.new("RGBA", rgba.size, (255, 255, 255, 255))
    page.alpha_composite(rgba)
    return ImageOps.invert(page.convert("L"))


def compress(mask, out: Path) -> None:
    """White lines with 16 levels of transparency, 4 bits a pixel. Compressing
    the result again gives the same file, so the build can be run twice."""
    from PIL import Image

    mask = mask.copy()
    mask.thumbnail((SIDE, SIDE), Image.LANCZOS)
    image = Image.new("P", mask.size)
    image.putdata([round(v / 17) for v in mask.getdata()])
    image.putpalette([255] * 48)
    image.save(out, "PNG", optimize=True, bits=4, transparency=bytes(i * 17 for i in range(16)))


def records(shipped: dict[str, dict], guide_manifest: list[dict]) -> list[dict]:
    """One licence record per shipped file, sorted by path."""
    out = {}
    for picture in shipped.values():
        source = SOURCES[picture["source"]]
        out[picture["path"]] = {
            "path": picture["path"], "source": picture["source"], "author": source["author"], **CC_BY_SA_4,
            "sourceUrl": f"{source['repo']}/blob/{source['commit']}/{picture['file']}",
            "changes": source["changes"]}
    for row in guide_manifest:
        note = "Compressed to 16 levels of transparency by Almanac."
        if row.get("upstreamName"):
            note = f"Derived from {row['upstreamName']} by workout-guide: {row['upstreamChanges']} {note}"
        out[row["graphic"]] = {
            "path": row["graphic"], "source": WORKOUT_GUIDE, "author": row["licenseAuthor"],
            "license": row["license"], "licenseUrl": row["licenseUrl"],
            "sourceUrl": row.get("upstreamUrl") or "https://github.com/bryllim/workout-guide",
            "changes": note}
    for record in out.values():
        check_licence(record)
    return [out[path] for path in sorted(out)]


def write(lake: Path, resources: Path, shipped: dict[str, dict], guide_manifest: list[dict]) -> dict:
    """Writes every shipped picture and `exercise-pictures.json`, and fails the
    build on a licence that is not allowed or a file that is too big."""
    from PIL import Image

    catalogue = records(shipped, guide_manifest)
    files = []
    for source in SOURCES:
        wanted = {p["path"]: p for p in shipped.values() if p["source"] == source}
        folder = resources / source
        folder.mkdir(exist_ok=True)
        for path, picture in wanted.items():
            with Image.open(lake / source / picture["file"]) as image:
                compress(line_mask(image, source), resources / path)
            files.append(resources / path)
        for stale in folder.glob("*.png"):
            if f"{source}/{stale.name}" not in wanted:
                stale.unlink()
    for row in guide_manifest:
        path = resources / WORKOUT_GUIDE / row["graphic"]
        with Image.open(path) as image:
            mask = line_mask(image, WORKOUT_GUIDE)
        compress(mask, path)
        files.append(path)
    sizes = [f.stat().st_size for f in files]
    if max(sizes) > MAX_FILE_BYTES or sum(sizes) > MAX_TOTAL_BYTES:
        raise ValueError(f"BUILD FAILURE: pictures too big: largest {max(sizes)}, total {sum(sizes)} bytes.")
    (resources / "exercise-pictures.json").write_text(
        json.dumps(catalogue, indent=1, sort_keys=True, ensure_ascii=False) + "\n")
    return {"pictures shipped": len(files), "picture bytes": sum(sizes), "largest picture bytes": max(sizes)}
