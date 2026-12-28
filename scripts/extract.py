#!/usr/bin/env python3
"""Turn chapter 8 of the LFS book (single-page HTML) into a script for review."""
import re
import sys
from html.parser import HTMLParser

# Command blocks that must not run unattended
SKIP = re.compile(r"make\b.*\b(check|test|tests)\b|ninja\s+test|\btester\b|passwd\s+root|"
                  r"tzselect|^exec\s|test_summary|pytest|<[a-z]+>", re.M)


class Book(HTMLParser):
    def __init__(self):
        super().__init__()
        self.sections = []  # [title, [blocks]]
        self.headings = []
        self.title = None
        self.block = None

    def handle_starttag(self, tag, attrs):
        cls = dict(attrs).get("class") or ""
        if re.fullmatch(r"h[1-6]", tag):
            self.title = ""
        elif tag == "pre" and "userinput" in cls.split():
            self.block = ""

    def handle_endtag(self, tag):
        if re.fullmatch(r"h[1-6]", tag) and self.title is not None:
            text = " ".join(self.title.split())
            self.headings.append(text)
            # "8.5. Glibc" or "8.5 Glibc" starts a section; "8.5.1. ..." does not.
            # A heading of another chapter ends chapter 8.
            if re.match(r"(\d+\.\d+\.?\s|Chapter\s)", text):
                self.sections.append([text, []])
            self.title = None
        elif tag == "pre" and self.block is not None:
            if self.sections:
                self.sections[-1][1].append(self.block.strip("\n"))
            self.block = None

    def handle_data(self, data):
        if self.title is not None:
            self.title += data
        if self.block is not None:
            self.block += data


book = Book()
book.feed(open(sys.argv[1], encoding="utf-8").read())
chapter = [s for s in book.sections if re.match(r"8\.\d+\.?\s", s[0]) and s[1]]
if len(chapter) < 60:
    sample = [h for h in book.headings if "8" in h][:30]
    sys.exit(f"Only {len(chapter)} sections found. Headings seen: {sample}")

print("#!/bin/bash\n# Generated from the LFS book. REVIEW BEFORE RUNNING.")
for title, blocks in chapter:
    print(f"\n#### SECTION {title}")
    for block in blocks:
        if SKIP.search(block):
            print("# SKIPPED:\n" + "\n".join("#   " + line for line in block.splitlines()))
        else:
            print(block)
print(f"{len(chapter)} sections", file=sys.stderr)
