# Desktop parity regression checks
Run all six Godot tests in CI. The user-supplied 2D XML label checker is a separate diagnostic:
`python3 tools/parity/desktop-label-audit.py /path/to/2d/source .`
It performs literal text matching only. Dynamic captions from desktop.json and real catalogue items can be false negatives.
It cannot establish that a button works, or that its position matches the desktop game.
The 38.2 reference audit supplied by the user measured 154/250 labels; after this patch, the same check against the available reference measured 192/250. The executable civic test verifies all four Budget pages, five City Hall pages, transport, actual native policy changes, and placement preview.
