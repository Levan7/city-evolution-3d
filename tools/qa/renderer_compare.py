#!/usr/bin/env python3
"""Renderer parity check for City Evolution 3D.

Compares a Vulkan (RenderingDevice) screenshot with the OpenGL (Compatibility)
reference of the same frozen scene, region by region. Exits non-zero when any
region's brightness or contrast falls outside the tolerance.

Usage:
  renderer_compare.py REFERENCE_OPENGL.png CANDIDATE_VULKAN.png [--tolerance 0.05]

Regions are fractions of the frame, so the check works at any resolution.
"""
import argparse
import sys

from PIL import Image, ImageStat

# (name, left, top, right, bottom) as fractions of width and height.
REGIONS = [
    ("ground and road", 0.23, 0.80, 0.55, 0.95),
    ("snow roofs", 0.09, 0.40, 0.33, 0.53),
    ("water", 0.12, 0.08, 0.70, 0.18),
    ("houses", 0.37, 0.47, 0.59, 0.70),
]


def region_stats(path, box):
    img = Image.open(path).convert("L")
    w, h = img.size
    crop = img.crop((int(box[0] * w), int(box[1] * h), int(box[2] * w), int(box[3] * h)))
    stat = ImageStat.Stat(crop)
    return stat.mean[0], stat.stddev[0]


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("reference")
    parser.add_argument("candidate")
    parser.add_argument("--tolerance", type=float, default=0.05,
                        help="allowed relative difference in brightness and contrast")
    args = parser.parse_args()

    failed = False
    print(f"{'region':18s} {'brightness ref/cand':>22s} {'contrast ref/cand':>22s}  result")
    for name, *box in REGIONS:
        ref_mean, ref_std = region_stats(args.reference, box)
        cand_mean, cand_std = region_stats(args.candidate, box)
        mean_gap = abs(cand_mean - ref_mean) / max(ref_mean, 1e-6)
        std_gap = abs(cand_std - ref_std) / max(ref_std, 1e-6)
        ok = mean_gap <= args.tolerance and std_gap <= args.tolerance
        failed |= not ok
        print(f"{name:18s} {ref_mean:9.1f} / {cand_mean:6.1f}  {ref_std:9.1f} / {cand_std:6.1f}  "
              f"{'PASS' if ok else 'FAIL'} (brightness {mean_gap:.1%}, contrast {std_gap:.1%})")
    print("PARITY FAIL" if failed else "PARITY PASS")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
