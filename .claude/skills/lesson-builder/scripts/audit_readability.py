"""Report dense paragraphs and ineffective lists in lesson HTML.

Usage: python audit_readability.py 2569-1/DataCom/lesson-08.html 2569-1/OS/lesson-11.html
"""

from html.parser import HTMLParser
from pathlib import Path
import sys


class Audit(HTMLParser):
    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.frames = []
        self.paragraphs = []
        self.items = []
        self.lists = []
        self.nested_lists = 0

    def handle_starttag(self, tag, attrs):
        frame = {"tag": tag, "line": self.getpos()[0], "text": [], "items": 0,
                 "class": dict(attrs).get("class", "")}
        if tag == "ul" and any(parent["tag"] == "ul" for parent in self.frames):
            self.nested_lists += 1
        if tag in {"p", "li", "ul"}:
            self.frames.append(frame)
        if tag == "li":
            for parent in reversed(self.frames[:-1]):
                if parent["tag"] == "ul":
                    parent["items"] += 1
                    break

    def handle_data(self, data):
        for frame in reversed(self.frames):
            if frame["tag"] in {"p", "li"}:
                frame["text"].append(data)
                break

    def handle_endtag(self, tag):
        if tag not in {"p", "li", "ul"}:
            return
        if not self.frames or self.frames[-1]["tag"] != tag:
            return
        frame = self.frames.pop()
        length = len(" ".join("".join(frame["text"]).split()))
        if tag == "p":
            if "srcline" not in frame["class"].split():
                self.paragraphs.append((frame["line"], length))
        elif tag == "li":
            self.items.append((frame["line"], length))
        else:
            self.lists.append((frame["line"], frame["items"]))


for name in sys.argv[1:]:
    audit = Audit()
    audit.feed(Path(name).read_text(encoding="utf-8"))
    print(name)
    print("  paragraphs:", len(audit.paragraphs), ">350 chars:",
          [(line, length) for line, length in audit.paragraphs if length > 350])
    print("  lists:", len(audit.lists), "nested:", audit.nested_lists, "single-item:",
          [line for line, count in audit.lists if count == 1])
    print("  list items:", len(audit.items), ">350 chars:",
          [(line, length) for line, length in audit.items if length > 350])
