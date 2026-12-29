#!/usr/bin/env python3
"""Compare paired screenshots without claiming pixel-perfect renderer parity.

Run in CI on the frozen Alpha 9.6 scenario. Large discrepancies are visible in
the report and images; movement, shadow filtering and cloud edge blending can
cause small differences. Use a central world-only crop to avoid HUD pixels.
"""
import argparse
from pathlib import Path
import json
import numpy as np
from PIL import Image

SCENES = ("winter-wide", "winter-close", "winter-flight", "snow-clear", "dusk", "clear", "storm", "night", "night-wide")

def load(prefix, scene):
    image = Image.open(f"{prefix}-{scene}.png").convert("RGB")
    width, height = image.size
    # Exclude title/HUD and inspect the city/terrain itself.
    image = image.crop((int(width*.15),int(height*.10),int(width*.84),int(height*.78)))
    return np.asarray(image, dtype=np.float32) / 255.0

def stats(rgb):
    luma=rgb @ np.array([.2126,.7152,.0722])
    sat=rgb.max(axis=2)-rgb.min(axis=2)
    return {"mean_luma":float(luma.mean()),"p10":float(np.quantile(luma,.10)), "p90":float(np.quantile(luma,.90)),
            "mean_saturation":float(sat.mean()),"white_clipping":float((rgb.min(axis=2)>.98).mean())}

def main():
    ap=argparse.ArgumentParser()
    ap.add_argument("gl")
    ap.add_argument("vk")
    ap.add_argument("--output",type=Path,required=True)
    a=ap.parse_args()
    results={}
    for scene in SCENES:
        gl,vk=load(a.gl,scene),load(a.vk,scene)
        if gl.shape!=vk.shape:
            raise ValueError(f"{scene}: resolutions differ")
        left,right=stats(gl),stats(vk)
        delta={k:round(right[k]-left[k],4) for k in left}
        # Gross-regression tolerances, not a certification of visual identity.
        plausible=abs(delta["mean_luma"])<=.10 and abs(delta["p10"])<=.13 and abs(delta["p90"])<=.13 and abs(delta["mean_saturation"])<=.10 and abs(delta["white_clipping"])<=.15
        results[scene]={"reference":left,"vulkan":right,"delta":delta,"mean_absolute_rgb_error":float(np.abs(gl-vk).mean()),"within_review_thresholds":plausible}
        print(f"{scene}: {'within review bounds' if plausible else 'REVIEW REQUIRED'}, luma Δ {delta['mean_luma']:+.3f}, white clip Δ {delta['white_clipping']:+.3f}, color Δ {delta['mean_saturation']:+.3f}")
    a.output.write_text(json.dumps(results,indent=2)+"\n")
    if not all(r["within_review_thresholds"] for r in results.values()):
        raise SystemExit("Vulkan appearance needs further calibration; review paired screenshots.")
    print("All scenes within rough review thresholds; human visual comparison still required.")

if __name__=="__main__":
    main()
