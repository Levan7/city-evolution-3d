# Preview 39 · Godot 3D Alpha 8

This update synchronizes the Preview 39 C++ simulation, keeping the Godot
resource and legacy XML adapters. It does not change 2D gameplay rules.

- Starter village retains $100,000; empty city retains $200,000.
- Preview 39 native maintenance, route recovery, construction and lifetime fixes.
- Actual surface rail routes render early and late steam, diesel and electric
  trains, period coaches, coupled consists, and non-electric stack exhaust.
- Water rain rings and distant water simplification; cached normal overview
  at extreme orthographic zoom. Detailed chunks and actors resume on zoom-in.
- Direct world-seed entry, saved world options, graphics preferences, exact
  tech/price tooltips, all 19 commodity stock maps; F6 City Hall, F7 Budget,
  Shift+F7 sky, F12 quicksave (F5 remains), B bulldoze, 1–9 map views, 0
  commodity cycle, backtick normal map.
- Master output limiter and reference default music/effects gains for fresh
  profiles. Existing saved audio preferences are preserved.
- Mayor annual cap matches the 2D maximum; full autonomy uses cash minus reserve.
- Windows and Linux remain in a single desktop CI workflow. Both jobs run the
  native construction catalogue regression and Godot Alpha 8 regression.

## Verification

Run `python tools/check_native_parity.py /path/to/2d-checkout` whenever 2D is
updated. This checks every native file and allows only the two documented
adapter differences. A native match is not proof of complete Godot UI,
art, audio or interaction equivalence. Run the native catalogue test and
the nine Godot scripts in the desktop workflow.

The new native smoke test places all 97 construction groups into valid
fixtures with prerequisites and executes a simulation day. It is deliberately
not a claim that every recipe and supply chain has been tested exhaustively.

The Godot test uses the authorized bundled transport sandbox and temporary
copies with different tech levels to verify real route and era records.

## Known limits

This is an Alpha, not a certified 100% parity release. Remaining areas include
complete state-driven building and venue animations, detailed aircraft and
emergency effects, weather and coast art, exhaustive UI/supply chain and save
tests, and actual GPU/Wayland/Windows packaging validation. See the accompanying
Preview 39 parity audit for every checklist item and the prioritized roadmap.
