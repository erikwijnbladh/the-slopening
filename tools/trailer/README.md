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
| `horizon` | 132 | Pull back from the Drift Inn, break through cloud and raise the original vacuum. |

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


## Store gameplay video

The 33.1 second gameplay video keeps the game HUD and stereo mix. It
starts on a fresh beach. Vacuum the first duck, sell a $20 haul, buy the
Seat Sweeper for $15 and head straight back to the sand. The script cuts
to campaign saves from trips 25, 58, 68 and 70. The last 72 frames put
the title over a live view of that island.

Use the same `TRIPS` folder as above. Leave the game controls alone and
disconnect controllers while recording. A real-time frame rate is optional.
Godot advances two physics steps per frame, even on a slow renderer.

```sh
python3 tools/trailer/gameplay.py dist/store --fixtures "$TRIPS" --audit
python3 tools/trailer/gameplay.py dist/store --fixtures "$TRIPS"
python3 tools/trailer/gameplay.py dist/store --encode dist/store/gameplay.avi --preview
```

This records a fresh `gameplay.avi` in the output folder and encodes a
1920 × 1080 MP4. The preview command reuses the recording at 1280 × 720.
The script creates a temporary copy of the game with Movie Maker's window
size and JPEG quality set for the shoot. It checks the sale, upgrade,
flight path, frame count and audio duration. Allow space for the recording,
project copy, imports and finished video. `--encode` checks the existing
source and runs the mastering and motion checks without opening Godot.

## Cinematic close-ups

The insert shots are staged in Blender with the same meshes as the game.
The duck, hand tools, palms and props come from the project's GLB files.
`stage.py` builds the set and lights it. The shots use Cycles, depth of field,
motion blur and original camera and prop animation. For example, install
the Blender Python module in a separate Python 3.13 environment and run

```sh
python3.13 -m venv dist/film
. dist/film/bin/activate
python -m pip install bpy==5.2.6
mkdir -p dist/shoot/reels
python tools/trailer/inserts.py duck dist/shoot/proof --test 0 34 61 --width 736 --samples 5
for scene in duck gauge reverse
do
    python tools/trailer/inserts.py "$scene" dist/shoot/reels --samples 9
done
for scene in leaf pump bug
do
    python tools/trailer/hero.py "$scene" dist/shoot/reels --samples 10
done
python tools/trailer/hero.py mascot dist/shoot/reels --samples 12
python tools/trailer/lagoon.py lagoon dist/shoot/reels --samples 13
```

By default each take renders at 1920 × 1080 and skips existing frames.
Use a fresh output directory for a new version of a shot. The full sequence
is expensive on CPU. Use `--test` with specific frame numbers to check a
camera or lighting change before committing to the render.

The duck and glasses move on every frame of the title shot. After the
announcement and squeak, leave a beat of black. The final camera move
uses the game's launch code in `src/orbit/ascent.gd` with a wider gap
between the headlands. The original tool rises into view just before the
motor comes back. Cut to black on the first rev.


## Short cuts for phones

The portrait shots use a second set of cameras. They keep the nozzle,
the duck and the horizon visible at 9∶16. Give Godot a 1080 × 1920
window. The shop counter shows one real row above its product card.
The first 15 seconds play through the duck and sunglasses. The 20-second
version adds the climb after a short pause. Both use the same music and
effects edit in `short.flac` with no announcement.

```sh
python3 tools/trailer/capture.py dist/shoot --skip-import --fixtures "$TRIPS" --phone
python tools/trailer/hero.py spring dist/shoot/reels --width 1080 --samples 9
python tools/trailer/lagoon.py buoy dist/shoot/reels --width 1080 --samples 9
python3 tools/trailer/edit.py dist/shoot --phone 15 --out dist/This-Beach-Sucks-Short-15s.mp4
python3 tools/trailer/edit.py dist/shoot --phone 20 --out dist/This-Beach-Sucks-Short-20s.mp4
```

To shoot just one group, replace `--phone` on the capture command with
`--only phone` for the early game, `--only tower` for the sculpture,
`--only lettering` for the title or `--only flight` for the ascent. Both
shorts share lossless intermediates in the `portrait` directory.

## Exposing the last camera move

For a quick cut use the 132 original frames. For the master, record the
same shot at 300 fps. There are ten views for every frame in the edit.
`shutter.py` opens the virtual shutter across six of those views and
integrates the light before the colour grade. This lets the moving hotel,
palms and boat sails blur naturally as the camera accelerates. The first
and last frames, duration, sound and title timing stay the same.

```sh
python3 tools/trailer/capture.py dist/shoot --skip-import --only horizon --shutter
python3 tools/trailer/shutter.py dist/shoot/horizon-samples --frames dist/shoot/horizon --tease dist/One-more-job.mp4
```

`--frames` replaces the 132 ascent frames in the specified folder. Keep
them separate from the 1,320 shutter samples. Pass just `--tease` to
export a five-second 60 fps version directly from the samples with
one shorter exposure every 1/60 s. It uses the last five seconds of the
portrait mix. The capture works in portrait too. Use `--only flight`
and `flight-samples`, add `--phone` to `shutter.py` and direct the
frames into the `flight` folder.

## Editing and sound

Use FFmpeg and ffprobe 7.1 with libx264, libfreetype and drawtext. The
finished 48 kHz stereo mix in `mix.m4a` includes the music, announcement,
motor, surf, shop and destruction effects. The trailer uses an original
score and voice made with OpenAI Sound. See `timeline.py` for the
frame-accurate edit. There are 25 shots and 1,470 frames at 30 fps.

```sh
python3 tools/trailer/timeline.py
python3 tools/trailer/edit.py dist/shoot --ready
python3 tools/trailer/edit.py dist/shoot --out dist/This-Beach-Sucks-Trailer.mp4
python3 tools/trailer/edit.py dist/shoot --preview --out dist/This-Beach-Sucks-Preview.mp4
python3 tools/trailer/edit.py dist/shoot --sdh --out dist/This-Beach-Sucks-Captioned.mp4
```

The optional `--ready` step colour grades complete shots while later shots
are still rendering. The editor keeps lossless RGB intermediates under
`conform` in the capture folder and reuses them until the source frames
or edit change. It checks every input and fails on missing frames when
assembling the movie.

The 1080p master and 720p preview are H.264 / AAC, with BT.709 video,
a fast-start header, and dialogue in the lower matte. Use `--clean`
for a version without burned-in subtitles or `--sdh` for switchable
English captions including the key sounds. The editor writes matching
SRT and WebVTT files. The `.en` tracks contain dialogue. The `.en.sdh`
tracks include the music, action and sound cues. Both portrait shorts
get their own SDH files. Only the longer cuts include the sound of the
motor coming back after the title.

The editor checks picture dimensions, frame count, frame rate, duration,
sound sync and colour tags before replacing the destination. The final
files use limited-range 4:2:0 video with the BT.709 matrix, primaries and
transfer function. The intermediate shots stay in full-range RGB.

The final check reads every frame timestamp and compares adjacent
decoded pictures. Only the black frames around the ascent may repeat.
To run the check again on an exported video, use

```sh
python3 tools/trailer/check_motion.py dist/This-Beach-Sucks-Trailer.mp4
```
