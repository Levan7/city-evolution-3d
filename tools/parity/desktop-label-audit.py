#!/usr/bin/env python3
"""Parity check: every menu, tab, window and button label in the 2D game must exist in the 3D game.

Usage: parity_check.py <2D source root> <3D project root>
Reads the 2D layouts (XML text-caption, window titles, tool names) and searches the 3D
GDScript and native sources for the same labels. Prints the missing items grouped by window.
Exit code 1 if anything is missing, so it can gate CI once the gaps are closed.
"""
import re, sys, pathlib, xml.etree.ElementTree as ET

two_d, three_d = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
gui = two_d / "data" / "gui"

# 2D windows: the layouts a player sees, grouped by the window they belong to.
WINDOWS = {
    "City Hall": ["cityhall.xml"],
    "Budget and public services": ["publicservices.xml"],
    "Transport report": ["transport.xml"],
    "Main menu": ["mainmenu.xml"],
    "New world": ["newgame.xml"],
    "Load / save": ["loadgame.xml", "savegame.xml"],
    "Options": ["options.xml"],
    "Credits": ["credits.xml"],
    "Help": ["helpwindow.xml"],
    "Minimap": ["minimap.xml", "minimapswitchbuttons.xml"],
    "Advisors": ["advisors.xml"],
    "Port trade history": ["porttradehistory.xml"],
    "Property": ["property.xml"],
    "Statistics": ["mps.xml"],
    "City paper": ["city-paper.xml"],
}

def norm(s):
    s = re.sub(r"[^a-z ]+", " ", s.lower())
    return re.sub(r"\s+", " ", s).strip()

def captions(path):
    if not path.exists():
        return []
    root = ET.parse(path).getroot()
    out = []
    for el in root.iter("text-caption"):
        t = (el.text or "").strip()
        if len(norm(t)) >= 3:
            out.append(t)
    for el in root.iter("Paragraph"):   # fixed labels in some windows
        t = (el.text or "").strip()
        if 3 <= len(norm(t)) <= 60 and not t.startswith("%"):
            out.append(t)
    return out

# 3D side: all project text the player can see (GDScript, native bridge strings, tools).
haystack = ""
for p in list(three_d.glob("game/**/*.gd")) + list(three_d.glob("native/*.cpp")) + list(three_d.glob("native/*.hpp")):
    if ".godot" in p.parts:
        continue
    haystack += p.read_text(errors="ignore") + "\n"
hay = norm(haystack)

total = 0
missing_by_window = {}
for window, files in WINDOWS.items():
    labels = []
    for f in files:
        labels += captions(gui / f)
    labels = sorted(set(labels))
    missing = [l for l in labels if norm(l) and norm(l) not in hay]
    total += len(labels)
    if missing:
        missing_by_window[window] = missing
    print(f"{window:30s} {len(labels) - len(missing):3d}/{len(labels):<3d} labels found", flush=True)

# Build tools: every 2D tool name must have a 3D equivalent (the native catalogue or a label).
tools = [t.get("name") for t in ET.parse(gui / "buttonpanel.xml").getroot().iter("tool")]
tool_missing = [t for t in tools if t and t.replace("BPM", "").replace("Button", "").lower() not in hay.replace(" ", "")]
print(f"{'Build tools':30s} {len(tools) - len(tool_missing):3d}/{len(tools):<3d} tools found (matched by name fragment)")
if tool_missing:
    missing_by_window["Build tools"] = tool_missing

print()
for window, items in missing_by_window.items():
    print(f"MISSING in 3D: {window} ({len(items)})")
    for i in items[:40]:
        print("   -", i)
    if len(items) > 40:
        print(f"   ... and {len(items) - 40} more")
print()
gaps = sum(len(v) for v in missing_by_window.values())
print(f"PARITY: {total + len(tools) - gaps} of {total + len(tools)} checked items present; {gaps} missing")
sys.exit(1 if gaps else 0)
