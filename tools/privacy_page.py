#!/usr/bin/env python3
"""Writes docs/web/privacy.html from docs/PRIVACY.md. Nothing is uploaded.

The page is a draft: it asks search engines to stay away, and the gaps the
publisher must fill are marked. `--check` only says whether the page is current.
"""
import html
import re
import sys
from pathlib import Path

DOCS = Path(__file__).resolve().parent.parent / "docs"
SOURCE, PAGE = DOCS / "PRIVACY.md", DOCS / "web" / "privacy.html"

STYLE = """
:root{color-scheme:light dark;--ink:#1c1b19;--soft:#5d5a54;--paper:#fbfaf7;--line:#dcd8cf;--gap:#ffe9a8}
@media(prefers-color-scheme:dark){:root{--ink:#eceae5;--soft:#aaa69d;--paper:#171614;--line:#3a3733;--gap:#5a4a12}}
body{margin:0;background:var(--paper);color:var(--ink);font:17px/1.6 Georgia,"Times New Roman",serif}
main{max-width:44rem;margin:0 auto;padding:3rem 1.25rem 5rem}
h1{font-size:2rem;line-height:1.2}h2{font-size:1.3rem;margin-top:2.5rem}
aside{border-left:3px solid var(--line);padding-left:1rem;color:var(--soft)}
mark{background:var(--gap);color:inherit;padding:0 .2em}
.table{overflow-x:auto}table{border-collapse:collapse;width:100%;font-size:.95rem}
th,td{text-align:left;vertical-align:top;border-bottom:1px solid var(--line);padding:.6rem .75rem .6rem 0}
"""


def inline(text):
    text = html.escape(" ".join(text.split()), quote=False)
    text = re.sub(r"`([^`]+)`", r"<code>\1</code>", text)
    text = re.sub(r"\*\*([^*]+)\*\*", r"<strong>\1</strong>", text)
    text = re.sub(r"\*([^*]+)\*", r"<em>\1</em>", text)
    return re.sub(r"\[([^\]]+)\]", r"<mark>[\1]</mark>", text)


def table(lines):
    rows = [[cell.strip() for cell in line.strip().strip("|").split("|")] for line in lines]
    head = "".join(f"<th>{inline(cell)}</th>" for cell in rows[0])
    body = "".join("<tr>" + "".join(f"<td>{inline(c)}</td>" for c in row) + "</tr>\n" for row in rows[2:])
    return f'<div class="table"><table>\n<tr>{head}</tr>\n{body}</table></div>'


def block(text):
    lines = text.split("\n")
    if text.startswith("# "):
        return f"<h1>{inline(text[2:].replace(' (draft)', ''))}</h1>"
    if text.startswith("## "):
        return f"<h2>{inline(text[3:])}</h2>"
    if text.startswith(">"):
        return ("<aside><p><strong>Draft for legal review.</strong> Not published. "
                "Marked items are still to be completed.</p></aside>")
    if text.startswith("|"):
        return table(lines)
    if text.startswith("- "):
        items = re.split(r"\n- ", text[2:])
        return "<ul>\n" + "".join(f"<li>{inline(item)}</li>\n" for item in items) + "</ul>"
    if text.startswith("**Publisher"):
        return "<p>" + "<br>".join(inline(line) for line in lines) + "</p>"
    return f"<p>{inline(text)}</p>"


def page():
    source = SOURCE.read_text(encoding="utf-8")
    source = re.sub(r"<!-- repo only -->.*?<!-- /repo only -->", "", source, flags=re.S)
    blocks = [block(part.strip("\n")) for part in re.split(r"\n\s*\n", source) if part.strip()]
    return ('<!DOCTYPE html>\n<html lang="en">\n<head>\n<meta charset="utf-8">\n'
            '<meta name="viewport" content="width=device-width, initial-scale=1">\n'
            '<meta name="robots" content="noindex">\n<title>Almanac privacy notice</title>\n'
            f"<style>{STYLE}</style>\n</head>\n<body>\n<main>\n" + "\n".join(blocks) + "\n</main>\n</body>\n</html>\n")


if __name__ == "__main__":
    if "--check" in sys.argv:
        current = PAGE.exists() and PAGE.read_text(encoding="utf-8") == page()
        sys.exit(None if current else "docs/web/privacy.html is out of date: run python3 tools/privacy_page.py")
    PAGE.parent.mkdir(exist_ok=True)
    PAGE.write_text(page(), encoding="utf-8")
