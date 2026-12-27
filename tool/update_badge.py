"""Sürüm rozetindeki sürüm yazısını günceller: python3 tool/update_badge.py 2.0.5"""
import re
import sys

ver = sys.argv[1].lstrip("v")
path = "docs/assets/badge-release.svg"
with open(path, encoding="utf-8") as f:
    svg = f.read()
svg = re.sub(r"v\d[0-9A-Za-z.+-]*", "v" + ver, svg)
with open(path, "w", encoding="utf-8", newline="\n") as f:
    f.write(svg)
