#!/usr/bin/env python3
"""Writes assets/i18n/strings.csv (Godot CSV translation) from translations.py.
Checks that every translation keeps the same %d / %s placeholders as its key."""
import csv, os, re, sys
sys.path.insert(0, os.path.dirname(__file__))
from translations import LOCALES, T

root = os.path.join(os.path.dirname(__file__), "..", "..")
out = os.path.join(root, "assets", "i18n", "strings.csv")
bad = 0
for key, vals in T.items():
    if len(vals) != len(LOCALES):
        print("wrong column count:", key); bad += 1
    want = re.findall(r"%[0-9]*[sd%]", key)
    for loc, v in zip(LOCALES, vals):
        if re.findall(r"%[0-9]*[sd%]", v) != want:
            print("placeholder mismatch [%s]: %s -> %s" % (loc, key, v)); bad += 1
# every tr("...") key used in the game scripts needs a translation
import glob
for f in glob.glob(os.path.join(root, "scripts", "**", "*.gd"), recursive=True):
    for k in re.findall(r'tr\("((?:[^"\\]|\\.)*)"\)', open(f, encoding="utf-8").read()):
        if k not in T:
            print("missing translation: %s (%s)" % (k, os.path.relpath(f, root))); bad += 1
if bad:
    sys.exit(1)
os.makedirs(os.path.dirname(out), exist_ok=True)
with open(out, "w", newline="", encoding="utf-8") as f:
    w = csv.writer(f)
    w.writerow(["keys"] + LOCALES)
    for key, vals in T.items():
        w.writerow([key] + vals)
print("wrote %d keys x %d locales to %s" % (len(T), len(LOCALES), os.path.relpath(out, root)))
