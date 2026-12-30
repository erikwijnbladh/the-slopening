# This Beach Sucks

There’s a holiday resort buried under this beach. The shack by the water pays for every scoop. Start with a pocket vacuum, sell the sand and buy a wider nozzle. Keep going until the whole island fits in the viewfinder.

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

## A longer hose

Buy any upgrade at the cash shack to unlock **Launch into orbit**. Select it in the shop, on the title screen or in the pause menu. The shortcut in the shop is **Tab** or **View**. You can leave a half-finished tunnel and come back to it later.

| Action | Keyboard and mouse | Controller |
| --- | --- | --- |
| Aim | Mouse | Right stick |
| Spin | WASD or middle drag | Left stick |
| Spin faster | Hold Shift | Hold left stick in |
| Vacuum | Left mouse | RT |
| Power surge after unlocking | Right mouse | LT |
| Zoom | Space or scroll | A |
| Find more material | Tap R | Tap Y |
| Sell and upgrade | E | X |
| Controls | Tab | View |
| Pause | Esc | Menu |

Hold the vacuum over one patch to strip off three layers. The deeper layers pay more. Try pulling a building off the surface, then spin the world under the nozzle to carve a trench. Press **E** or **X** anywhere in orbit to sell. A full bin sells automatically if there’s nothing you can buy. When you can afford a part, the motor stops at the next full bin so you can choose an upgrade. Prices here are in millions. Your beach cash and your orbital earnings stay separate.

Clear **94%** of a world, release the vacuum and press it again to pull out the core. Follow the prompts on the report. If you run out of places to aim, tap **R** or **Y** to find more.

Choose **Return to the beach** in the pause menu to go back to your island. Each save slot remembers your view, cargo, purchases and the holes you made in space.

## Sculpture park

After the final sweep, select **Sculpture park** on the resort report. You can reopen the report at the shack. Clear 96% of a sculpture in as few scoops as possible. You get the biggest nozzle, unlimited bin space, flight and three power surges. Aim for supports to bring a whole section down in one go.

Fort Bucket is available when the resort reopens. Collect six souvenirs to unlock Triple Scoop and all twelve to take on Duck on Duty. Each beach remembers your best scoop counts. A round leaves your resort and cash untouched. Tap **R** or **Y** to return to the start, or pause to restart, change sculptures or leave the park.

## Development

The [trailer guide](tools/trailer/README.md) covers the scripted game cameras, Blender close-ups, captions, sound mix and video export.

See the [Steam page draft and artwork guide](docs/steam.md) for copy, capsule generation, [local SteamPipe staging](docs/steam.md#stage-a-local-steampipe-preview) and release checks.

To make desktop playtest archives, install the matching Godot export templates and run `python3 tools/package.py` from the repository root. Add `--target Windows`, `--target Linux` or `--target macOS` to build one platform. The script writes zip files under `dist/`. The standalone game and its data belong together. The Windows playtest is unsigned. The universal Mac build uses ad-hoc signing and has no Apple notarization.

### Testing

Run `python3 tools/check.py` from the checkout with Python 3.10+ and Godot on your PATH. The runner imports assets, checks the exit code and looks for engine errors and a completion message for each test. The default suite covers the first trip, terrain, controls, save recovery, ending, sculpture park and the journey from the beach into space. Add `--only first_trip park` to select tests. Use `--only grid orbit targets flight route cosmos outer` for the globe geometry, economy, camera picking, saves and replay.

For the longer campaign checks, run `python3 tools/check.py --full`. This adds three simulations of the upgrade economy and a full beach sweep through the actual camera, physics raycasts, mesh rebuilds, purchases and final settlement. A separate camera test uses the find key and the orbit shop to work through all 42 upgrades and reach deep space. The timing estimates are for tuning. Actual play time depends on how you explore.

Run `python3 -m unittest discover -s tests` for the offline packaging, SteamPipe staging and trailer checks.

To run just one Godot script after import, use `godot --headless --fixed-fps 60 -s tests/first_trip.gd`. For one shopping strategy, use `godot --headless -s tests/economy.gd -- 0` with `0`, `1` or `2`.

### Project layout

- [Sand](src/world/sand.gd) stores a 3D density field and detects cave-ins. [Terrain](src/world/terrain.gd) rebuilds the changed chunks and their collision shapes.
- [Career](src/play/career.gd) contains the prices, volumes, upgrade curves and earnings.
- [Orbit](src/orbit) contains the launch, spherical terrain, orbital shop, star catalogues and the last assignment. The [map converter](tools/art/earth.py) rebuilds the coastal data from [Natural Earth](licenses/Natural-Earth.txt). After updating the map, run `godot --headless -s tools/globe.gd` to rebuild the playable globe. The grid test compares all 10,242 tiles and the rendered surface against a fresh subdivision.
- [Art tools](tools/art) rebuild the included models using Blender 4.3.2. Run `blender -b -t 4 --factory-startup --python-exit-code 1 -P tools/art/build.py` from the checkout. This overwrites the generated models.
- For the shop previews, append `-- catalog` to the Blender command above. Run `godot --audio-driver Dummy -s tools/catalog.gd` with a display to recreate [the equipment sheet](assets/catalog.png). Only the PNG needs to ship. The temporary meshes go to `build/catalog/`.
- Rebuild the [sand sculptures](tools/sculptures.gd) with `godot --headless -s tools/sculptures.gd`. Each compressed resource holds an editable volume, the original surface heights and the starting collision map.
- The [licenses](licenses) directory contains the Godot, font and map notices. Music and sound effects were made with OpenAI Sound. The art tools generate the original models for this game.
