#!/usr/bin/env python3
"""Collect download links, dependencies and commands for desktop packages from BLFS."""
import re
import sys
import urllib.parse
import urllib.request
from html.parser import HTMLParser

BASE = "https://www.linuxfromscratch.org/blfs/view/13.1-systemd/"
ROOTS = ["wayland", "wayland-protocols", "libdrm", "mesa", "libinput", "libxkbcommon",
         "xkeyboard-config", "pixman", "fontconfig", "cairo", "pango", "gdk-pixbuf",
         "seatd", "wlroots", "gtk3", "dejavu-fonts"]


class Page(HTMLParser):
    def __init__(self):
        super().__init__()
        self.links, self.blocks, self.downloads, self.deps = [], [], [], []
        self.title, self.text = "", ""
        self.pre = self.kind = None
        self.in_title = False

    def handle_starttag(self, tag, attrs):
        a = dict(attrs)
        cls = (a.get("class") or "").split()
        if tag == "title":
            self.in_title = True
        elif tag == "p" and cls and cls[0] in ("required", "recommended"):
            self.kind = cls[0]
        elif tag == "pre" and ("userinput" in cls or "root" in cls):
            self.pre = ""
        elif tag == "a" and a.get("href"):
            self.links.append(a["href"])
            if self.kind:
                self.deps.append((self.kind, a["href"]))
            if "ulink" in cls and re.search(r"\.(tar\.\w+|tgz|patch|zip)$", a["href"]):
                self.downloads.append(a["href"])

    def handle_endtag(self, tag):
        if tag == "title":
            self.in_title = False
        elif tag == "p":
            self.kind = None
        elif tag == "pre" and self.pre is not None:
            self.blocks.append(self.pre.strip())
            self.pre = None

    def handle_data(self, data):
        if self.in_title:
            self.title += data
        if self.pre is not None:
            self.pre += data
        self.text += data


def fetch(url):
    req = urllib.request.Request(url, headers={"User-Agent": "compaq-chan-build"})
    return urllib.request.urlopen(req, timeout=60).read().decode("utf-8", "replace")


def parse(url):
    page = Page()
    page.feed(fetch(url))
    return page


def main():
    index = parse(BASE + "index.html")
    known = {}
    for href in index.links:
        url = urllib.parse.urljoin(BASE, href).split("#")[0]
        known.setdefault(url.rsplit("/", 1)[-1].removesuffix(".html").lower(), url)
    queue, seen, order = [], set(), []
    for name in ROOTS:
        if name in known:
            queue.append(known[name])
        else:
            near = [k for k in known if name.split("-")[0] in k][:8]
            print(f"!! NOT IN BOOK: {name} (similar: {near})")
    while queue and len(seen) < 150:
        url = queue.pop(0)
        if url in seen:
            continue
        seen.add(url)
        try:
            page = parse(url)
        except Exception as error:
            print(f"!! FAILED {url}: {error}")
            continue
        deps = []
        for kind, href in page.deps:
            dep = urllib.parse.urljoin(url, href)
            if dep.startswith(BASE):
                deps.append((kind, dep))
                queue.append(dep.split("#")[0])
        order.append((url, page, deps))
    for url, page, deps in order:
        print(f"\n######## PAGE {url.removeprefix(BASE)} | {' '.join(page.title.split())}")
        for d in page.downloads:
            print("GET", d)
        for md5 in re.findall(r"MD5 sum:\s*([0-9a-f]{32})", page.text):
            print("MD5", md5)
        for kind, dep in deps:
            print("DEP", kind, dep.removeprefix(BASE))
        if "python-modules" not in url and "perl-modules" not in url:
            for block in page.blocks:
                print("--- cmd\n" + block)
    print(f"{len(order)} pages", file=sys.stderr)
    if len(order) < 10:
        sys.exit("Too few pages: the book layout is not what we expected")


main()
