"""Preflight check for lesson HTML. Usage: python validate_lesson.py 2569-1/OS/lesson-12.html [...]

Checks: quiz JSON parses, tf option order, mc/tf/msq answer spread, tag balance,
duplicate ids, h2/h3 ids, hardcoded hex fills, box-t icon wrapper, back-to-top button,
over-long non-svg/json lines. Exit code 1 if any hard failure.
"""
import json
import re
import sys
from collections import Counter
from pathlib import Path

TAGS = ["div", "svg", "figure", "table", "script", "h2", "h3", "ul", "ol", "li", "p"]


def check(path):
    html = Path(path).read_text(encoding="utf-8")
    fails, warns = [], []

    blocks = re.findall(r'<script type="application/json">(.*?)</script>', html, re.S)
    mc, tf, msq_len = Counter(), Counter(), Counter()
    tf_bad = 0
    for i, b in enumerate(blocks):
        try:
            data = json.loads(b)
        except Exception as e:
            fails.append(f"quiz block {i}: invalid JSON ({e})")
            continue
        for q in data.get("questions", []):
            t = q.get("type")
            if t == "mc":
                mc[q["correct"]] += 1
            elif t == "tf":
                tf[q["correct"]] += 1
                o = q["options"]
                if o[0]["t"] != "ถูก" or o[1]["t"] != "ผิด":
                    tf_bad += 1
            elif t == "msq":
                msq_len[len(q["correct"])] += 1
    if tf_bad:
        fails.append(f"{tf_bad} tf question(s) not ordered options[0]=ถูก, options[1]=ผิด")
    n_mc = sum(mc.values())
    if n_mc >= 8 and max(mc.values()) / n_mc > 0.40:
        warns.append(f"mc answer positions skewed: {dict(mc)}")
    n_tf = sum(tf.values())
    if n_tf >= 8 and max(tf.values()) / n_tf > 0.65:
        warns.append(f"tf true/false skewed: {dict(tf)}")

    for tag in TAGS:
        o = len(re.findall(r"<" + tag + r"(\s|>)", html))
        c = len(re.findall(r"</" + tag + r">", html))
        if o != c:
            fails.append(f"tag imbalance <{tag}> open={o} close={c}")

    ids = re.findall(r'\sid="([^"]+)"', html)
    dup = sorted({x for x in ids if ids.count(x) > 1})
    if dup:
        fails.append(f"duplicate ids: {dup}")
    for m in re.finditer(r"<(h[23])(\s[^>]*)?>", html):
        if "id=" not in (m.group(2) or "") and 'id="toc-title"' not in m.group(0):
            if "สารบัญ" in html[m.end():m.end() + 30]:
                continue
            fails.append(f"{m.group(1)} without id near: {html[m.end():m.end() + 40]!r}")

    hexes = re.findall(r'(?:fill|stroke)="#[0-9a-fA-F]{3,8}"', html)
    if hexes:
        fails.append(f"hardcoded hex colors: {hexes[:5]}")

    bad_box = re.findall(r'<p class="box-t">(?!<span class="ico">)', html)
    if bad_box:
        fails.append(f"{len(bad_box)} box-t header(s) missing <span class=\"ico\">")
    if 'id="top"' not in html:
        fails.append('missing <button id="top"> (quiz-engine.js throws without it)')
    if "</body>" not in html or "</html>" not in html:
        fails.append("missing </body></html>")

    long_lines = [
        len(l) for l in html.split("\n")
        if len(l) > 600 and "<svg" not in l and "application/json" not in l
    ]
    if long_lines:
        warns.append(f"{len(long_lines)} non-svg/json line(s) over 600 chars (max {max(long_lines)}): reformat")

    print(f"{path}: quiz blocks={len(blocks)} mc={dict(mc)} tf={dict(tf)} msq_correct_counts={dict(msq_len)}")
    for f in fails:
        print("  FAIL:", f)
    for w in warns:
        print("  WARN:", w)
    if not fails:
        print("  OK")
    return not fails


if __name__ == "__main__":
    results = [check(p) for p in sys.argv[1:]]
    sys.exit(0 if all(results) else 1)
