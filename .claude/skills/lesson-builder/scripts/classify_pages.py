"""Page triage: which slides must be viewed as images, which can be read as text.
Usage: python classify_pages.py deck.pdf [--json out.json]

A page is "visual" if it has any non-decorative image, any non-template vector drawing,
very little text (likely a picture/table-as-image), or a table-like text layout.
Decorative items = images/drawings that repeat on most pages (logos, header bars).
When in doubt the page is classed visual. Text pages should still be read via pdftotext
by the agent; this script never skips content, it only decides image vs text reading.
"""
import json
import sys
from collections import Counter

import fitz  # PyMuPDF


def classify(path):
    doc = fitz.open(path)
    n = len(doc)
    img_pages = Counter()
    draw_sigs = Counter()
    page_img = []
    page_draw = []
    for page in doc:
        xrefs = {i[0] for i in page.get_images(full=True)}
        page_img.append(xrefs)
        for x in xrefs:
            img_pages[x] += 1
        sigs = set()
        for d in page.get_drawings():
            r = d["rect"]
            sigs.add((round(r.x0 / 8), round(r.y0 / 8), round(r.width / 8), round(r.height / 8)))
        page_draw.append(sigs)
        for s in sigs:
            draw_sigs[s] += 1
    deco_img = {x for x, c in img_pages.items() if c >= max(3, 0.4 * n)}
    deco_draw = {s for s, c in draw_sigs.items() if c >= max(3, 0.4 * n)}

    result = []
    for i, page in enumerate(doc):
        text = page.get_text("text")
        tlen = len(" ".join(text.split()))
        imgs = page_img[i] - deco_img
        draws = page_draw[i] - deco_draw
        reasons = []
        if imgs:
            reasons.append(f"{len(imgs)} image(s)")
        if len(draws) >= 3:
            reasons.append(f"{len(draws)} vector shapes")
        if tlen < 120:
            reasons.append("almost no text")
        # table-like: many short lines
        lines = [l for l in text.splitlines() if l.strip()]
        if len(lines) >= 12 and sum(len(l) <= 14 for l in lines) / len(lines) > 0.6:
            reasons.append("table-like text")
        result.append({"page": i + 1, "visual": bool(reasons), "text_chars": tlen, "reasons": reasons})
    return result


if __name__ == "__main__":
    res = classify(sys.argv[1])
    vis = [r["page"] for r in res if r["visual"]]
    txt = [r["page"] for r in res if not r["visual"]]
    print(f"pages={len(res)} visual={len(vis)} text_only={len(txt)}")
    print("VISUAL (view as image):", vis)
    print("TEXT-ONLY (pdftotext ok):", txt)
    if "--json" in sys.argv:
        with open(sys.argv[sys.argv.index("--json") + 1], "w", encoding="utf-8") as f:
            json.dump(res, f, ensure_ascii=False, indent=1)
