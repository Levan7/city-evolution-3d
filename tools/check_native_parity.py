#!/usr/bin/env python3
"""Compare a 2D City Evolution source checkout with the Godot native core.
Only the exact SDL resource declarations and legacy libxml2 guard are normalized.
Exit nonzero on every other mismatch. No network access required.
"""
import argparse
from pathlib import Path
import sys

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("reference", type=Path, help="2D source root containing src/lincity")
args = parser.parse_args()
reference = args.reference / "src/lincity"
port = Path(__file__).resolve().parents[1] / "native/lincity"
if not reference.is_dir():
    parser.error(f"2D source directory not found: {reference}")
a = {p.relative_to(reference) for p in reference.rglob("*") if p.is_file()}
b = {p.relative_to(port) for p in port.rglob("*") if p.is_file()}
failures = sorted(a ^ b)
for p in sorted(a & b):
    original = (reference / p).read_bytes()
    actual = (port / p).read_bytes()
    if str(p) == "resources.hpp":
        original = original.replace(b"#include <SDL3_mixer/SDL_mixer.h>  // for MIX_Audio\n", b"")
        original = original.replace(b"#include <SDL3/SDL.h>       // for SDL_Surface\n", b"")
        start = original.find(b'#include "gui/Texture.hpp"')
        end = original.find(b"struct GraphicsInfo {", start)
        if start >= 0 and end >= 0:
            original = original[:start] + b"struct MIX_Audio;\nstruct TileSprite;\n\n" + original[end:]
    elif str(p) == "xmlloadsave.cpp":
        original = original.replace(b"#if LIBXML_VERSION >= 21300\n      if(xmlTextWriterClose", b"#if LIBXML_VERSION >= 21300 && !defined(CE_LIBXML2_LEGACY_DLL)\n      if(xmlTextWriterClose")
    if original != actual:
        failures.append(p)
for path in failures:
    print("DIFF", path)
print(f"Compared {len(a & b)} files; {len(failures)} unexpected differences.")
sys.exit(bool(failures))
