"""Whitespace-only reformatter: puts block-level tags on their own lines.
Usage: python reformat_html.py lesson-XX.html [...]

Only ADDS newlines. Aborts (without writing) if the text/tag content differs after
normalizing whitespace, so it cannot change what the lesson says.
"""
import re
import sys
from pathlib import Path

BREAK_AFTER = ["</h1>", "</h2>", "</h3>", "</h4>", "</p>", "</ul>", "</ol>", "</figure>",
               "</figcaption>", "</table>", "</thead>", "</tbody>", "</tr>", "</script>",
               "</nav>", "</div>", "</li>"]
BREAK_BEFORE = ["<h1 ", "<h1>", "<h2 ", "<h2>", "<h3 ", "<h3>", "<h4 ", "<h4>", "<p>", "<p ",
                "<ul>", "<ul ", "<figure>", "<figure ", "<table", '<div class="box',
                '<div class="quiz', '<div id="progress-wrap"', "<nav ", "<main>",
                '<script type="application/json">']


def normalize(html):
    out = []
    for part in re.split(r"(<[^>]*>)", html):
        if part.startswith("<") and part.endswith(">"):
            out.append(part)
        else:
            out.append(re.sub(r"\s+", " ", part).strip())
    return "".join(out)


def reformat(html):
    for t in BREAK_AFTER:
        html = html.replace(t, t + "\n")
    for t in BREAK_BEFORE:
        html = html.replace(t, "\n" + t)
    lines, out = [l.rstrip() for l in html.split("\n")], []
    for l in lines:
        if l.strip() == "" and out and out[-1].strip() == "":
            continue
        out.append(l)
    return "\n".join(out).strip() + "\n"


for name in sys.argv[1:]:
    p = Path(name)
    orig = p.read_text(encoding="utf-8")
    new = reformat(orig)
    if normalize(orig) != normalize(new):
        raise SystemExit(f"content mismatch, not written: {name}")
    p.write_text(new, encoding="utf-8")
    print(f"{name}: reformatted ({new.count(chr(10))} lines)")
