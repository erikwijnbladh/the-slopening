# Leave Nothing Behind

This directory contains production tools for the *This Beach Sucks* trailer.
The game does not load them. Use a separate output directory under `dist` or
outside the checkout. The commands below run from the project root.

## Godot photography

Use Godot 4.7.2 and Python 3.10 or later. Give the renderer a display large
enough for a 1920 × 1080 window and keep the controls idle. To check the
camera paths and game mechanics first, run

```sh
python3 tools/trailer/capture.py dist/shoot --audit
```

The first run uses `tests/clear_beach.gd -- capture` to play through the beach
and record one save per sale. Copy the printed **campaign directory** into
`TRIPS` below. These are test fixtures and the scripts leave player saves alone.

```sh
TRIPS="/absolute/path/to/qa-shots-…"
python3 tools/trailer/capture.py dist/shoot --skip-import --fixtures "$TRIPS" --proof
python3 tools/trailer/capture.py dist/shoot --skip-import --fixtures "$TRIPS"
```

Omit `--fixtures` to run a fresh campaign. Set `--godot` to select the
executable. Use `--only arrival kaiju`, for example, to shoot individual
groups. Proofs go into a separate `proof` subdirectory. A regular capture
overwrites the selected groups. The script checks exit codes, Godot errors
and completion markers. It prints a running count of the PNGs.

| Folder | Frames | Action |
| --- | ---: | --- |
| `arrival` | 322 | Fly in with a gull, collect the first finds, sell a full bin, fit the Seat Sweeper and get back to work. |
| `bills` | 29 | Pick up on trip 15 and buy the Leaf Eater. |
| `dig` | 381 | Cut a tunnel, uncover the boat, fly over the pool and replay the island's recovery. |
| `treats` | 31 | Push in on the ice cream sign. |
| `sweet` | 84 | Cut the last support under the sundae. |
| `kaiju` | 178 | Reveal the duck, aim at its base and bring it down. |
| `titles` | 150 | Render the animated logo, highlights and glints onto transparency. |

`beach.gd` runs the game in test mode with scripted inputs and camera moves.
It hides the HUD and uses the real upgrade screen. The first haul pays $29,
the first nozzle costs $15 and the balance falls to $14. The film skips the
rest of the first fill, travel time and intervening purchases. The island
time-lapse samples saves through trip 71 and plays the game's final sweep.

`park.gd` makes the cuts around each sculpture using the game's own raycasts,
terrain and debris simulation. It skips recovery time between setup shots.
The sundae takes two preparatory cuts and the duck takes 84. Each shot in the
film shows the final hit on the weakened sculpture. The capture fails if the
structure falls early or the final hit fails to finish the challenge.
