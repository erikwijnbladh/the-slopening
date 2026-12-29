# This Beach Sucks

You have a pocket vacuum. Someone has buried an entire holiday resort in sand. Fortunately the little shack by the water will pay for every scoop.

![Pulling a rubber duck out of the first dune with the Crumb Catcher](docs/first-look.png)

## Play the development build

Open [project.godot](project.godot) in **Godot 4.7.2 Standard**, let it import the assets, and press **F5**. The project uses the Compatibility renderer. The models, sound and typefaces are included.

1. Pick **Start vacuuming**. Hold the left mouse button and slowly sweep the dune in front of you. Try digging toward the ice cream cone.
2. Walk up to the striped cash shack or hold **R** to return. Press **E** to sell your haul.
3. Hover over a part or use the arrow keys to preview the upgrade. Click or press **Enter** to buy. A wider nozzle makes a visibly larger hole. A bigger bin buys you more time between trips.
4. Head back to the same spot. Look for deeper, more valuable sand, lost souvenirs and six buried landmarks. Try tunnelling under an overhang.

The island guide shows how much sand is left and lets you pin targets. Clear **96%** to unlock the final sweep at the shack. You can still explore and collect missing souvenirs afterwards.

| Action | Keyboard and mouse | Controller |
| --- | --- | --- |
| Move and look | WASD and mouse | Left and right sticks |
| Vacuum | Left mouse | RT |
| Power surge after unlocking | Right mouse | LT |
| Jump, double jump or thrust | Space | A |
| Sprint | Shift | Press left stick |
| Crouch | Ctrl | B |
| Sell and upgrade | E | X |
| Return to the shack | Hold R | Hold Y |
| Warp back from the shop with boots | R | Y |
| Flashlight | F | D-pad up |
| Island guide | Tab, then Q or E | View, then LB or RB |
| Pause | Esc | Menu |
| Fullscreen | F11 | Options |

Under **Options** or **How to play**, choose **Rebind keys**. Select a row and press a key. Keys already in use swap where possible. You can add keyboard shortcuts for vacuuming and power surges while keeping the mouse buttons. Press **Backspace** to clear an optional shortcut or **Esc** to cancel a change.

If an upgrade costs too much, choose **Track price** on its row. The meter under your cash counts the sand and finds in your bin. The shop highlights that upgrade when you can afford it. Select the same grey price again to stop tracking.

Buy the first pair of beach boots and **hold R** to travel to the shack. After selling, tap **R** in the shop to return to the exact spot and angle you left. Walking to the shop still works as usual.

On the guide's **Souvenirs** page, select any item you’ve found and choose **Clip to vacuum**. The miniature rides along on a spring, even when you change tools. Select it again to take it off.

You can also catch a beach ball with the vacuum and release it to launch. Try landing one in the hotel pool.

The game autosaves to the selected slot. Each of the three slots keeps its own terrain, upgrades, finds and position. A previous save is kept as a backup. Options include a toggle for the vacuum, reduced camera motion, vertical look inversion, view angle, graphics quality and separate volume controls.

## Sculpture park

After the final sweep, select **Sculpture park** on the resort report. You can reopen the report at the shack. Clear 96% of a sculpture in as few scoops as possible. You get the biggest nozzle, unlimited bin space, flight and three power surges. Aim for supports to bring a whole section down in one go.

Fort Bucket is available when the resort reopens. Collect six souvenirs to unlock Triple Scoop and all twelve to take on Duck on Duty. Each beach remembers your best scoop counts. A round leaves your resort and cash untouched. Tap **R** or **Y** to return to the start, or pause to restart, change sculptures or leave the park.

## Development

See the [Steam page draft and artwork guide](docs/steam.md) for copy, capsule generation, [local SteamPipe staging](docs/steam.md#stage-a-local-steampipe-preview) and release checks.

To make desktop playtest archives, install the matching Godot export templates and run `python3 tools/package.py` from the repository root. Add `--target Windows`, `--target Linux` or `--target macOS` to build one platform. The script writes zip files under `dist/`. The standalone game and its data belong together. The Windows playtest is unsigned. The universal Mac build uses ad-hoc signing and has no Apple notarization.

### Testing

Run `python3 tools/check.py` from the checkout with Python 3.10+ and Godot on your PATH. The runner imports assets, checks the exit code and looks for engine errors and a completion message for each test. The default suite includes the first trip, terrain, controls, save recovery, ending and sculpture park. Add `--only first_trip park` to select tests.

For the longer campaign checks, run `python3 tools/check.py --full`. This adds three simulations of the upgrade economy and a full beach sweep through the actual camera, physics raycasts, mesh rebuilds, purchases and final settlement. The test scripts camera positions and shopping choices. The timing estimates are for tuning. Actual play time depends on how you explore.

Run `python3 -m unittest discover -s tests` for the offline packaging and SteamPipe staging checks.

To run just one Godot script after import, use `godot --headless --fixed-fps 60 -s tests/first_trip.gd`. For one shopping strategy, use `godot --headless -s tests/economy.gd -- 0` with `0`, `1` or `2`.

### Project layout

- [Sand](src/world/sand.gd) stores a 3D density field and detects cave-ins. [Terrain](src/world/terrain.gd) rebuilds the changed chunks and their collision shapes.
- [Career](src/play/career.gd) contains the prices, volumes, upgrade curves and earnings.
- [Art tools](tools/art) rebuild the included models using Blender 4.3.2. Run `blender -b -t 4 --factory-startup --python-exit-code 1 -P tools/art/build.py` from the checkout. This overwrites the generated models.
- For the shop previews, append `-- catalog` to the Blender command above. Run `godot --audio-driver Dummy -s tools/catalog.gd` with a display to recreate [the equipment sheet](assets/catalog.png). Only the PNG needs to ship. The temporary meshes go to `build/catalog/`.
- Rebuild the [sand sculptures](tools/sculptures.gd) with `godot --headless -s tools/sculptures.gd`. Each compressed resource holds an editable volume, the original surface heights and the starting collision map.
- The [licenses](licenses) directory contains Godot and font notices. Music and sound effects were made with OpenAI Sound. The art tools generate the original models for this game.
