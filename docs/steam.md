# This Beach Sucks · Steam page draft

![This Beach Sucks store header](store-header.png)

## Short description

Vacuum up a beach. Sell the sand. Buy a bigger vacuum. Dig through dunes, uncover a buried resort and ask the guy at the shack why he sells a hose that reaches orbit.

## About this game

The hotel is missing. The ice cream cart is missing. You have a handheld vacuum, and the guy in the striped shack is willing to pay for sand.

**Start with a little hole.** Suck a tunnel straight through a dune, skim the surface for loose change or pull the floor out from under a whole shelf of sand. Every hole you dig stays there.

**Spend it all at the shack.** A wider nozzle takes a bigger bite. A stronger motor lets you reach the good stuff. Pick a part to save for and watch your next upgrade get closer with every scoop. Upgrade your boots and zip straight back to the exact hole you left. Eventually you can fly over the beach and swallow a dune in one gulp.

**Reopen the resort.** Follow the tips of umbrellas and the signs sticking out of the sand. Find six buried landmarks, track down twelve lost souvenirs and try to get a beach ball into the pool. You can even clip your favourite souvenir onto your vacuum.

**Try the long hose.** Your first purchase comes with a free extension. Look down at the little island you just left. Now point the nozzle at a coastline and pull the trigger.

- 33 beach upgrades and 42 more in orbit
- A map that changes as you dig
- Three bonus sand sculptures to bring down in as few scoops as possible
- Three independent autosave slots
- Keyboard remapping, controller support and adjustable camera motion
- Single player, offline, at your own pace

## Page settings to review

Consider a one-time **US$2.99** base price and review local prices in Steamworks. Suggested discovery tags include *Incremental*, *First-Person*, *Simulation*, *Relaxing*, *Destruction*, *Exploration* and *Singleplayer*. The current text is in English. Verify hardware support on each platform you intend to list.

### Art

From the repository root, after importing the project in Godot 4.7.2, run the following command with a graphical renderer. The art tool stages the game's own 3D models under a separate camera and shares the title screen's logo.

```sh
godot --audio-driver Dummy -s tools/store_art.gd
```

Look in `dist/art` or pass `-- /absolute/output/folder` to choose another folder. You can append individual keys such as `small hero` after the folder. The output goes in the following slots.

| Key | Pixels | Placement |
| --- | --- | --- |
| header | 920 × 430 | Store header and library header |
| small | 462 × 174 | Small capsule |
| main | 1232 × 706 | Main capsule |
| vertical | 748 × 896 | Vertical capsule |
| library | 600 × 900 | Library capsule |
| hero | 3840 × 1240 | Library hero, text free |
| logo | 1000 × 720 | Transparent library logo, try bottom left |

[Store assets](https://partner.steamgames.com/doc/store/assets/standard) · [Library assets](https://partner.steamgames.com/doc/store/assets/libraryassets) · [Capsule rules](https://partner.steamgames.com/doc/store/assets/rules)

### Screenshots and video

Use at least five 16∶9 gameplay captures at 1920 × 1080 or higher. Show the first small scoop, a tunnel, a find, a powered-up vacuum and a landmark reveal. Keep the more distant destinations and the final discovery a surprise. Keep artwork in the capsule slots. Review the age suitability of every screenshot, marking at least four suitable for all ages if appropriate.

Lead with the tool already working. Show the sale and the first upgrade before jumping to the bigger intakes. For the [gameplay trailer](https://partner.steamgames.com/doc/store/trailer), use 1920 × 1080, 30 fps, high bitrate H.264 and stereo AAC. Check how it reads with sound off. See the [gameplay capture guide](../tools/trailer/README.md#store-gameplay-video) for the scripted takes.

Use the 49-second [cinematic trailer](../tools/trailer/README.md) as a second video. It mixes in-game footage with staged close-ups of the models. Leave the last five seconds in. The vacuum coming back on after the title is the tease. The shorter portrait edits are for social posts.

### Content survey draft for review

> AI tools assisted with development, including code, text, interface design and scripts for modelling the game's 3D objects and rendering its artwork. The music, sound effects and the trailer’s announcer were made with OpenAI Sound. The game runs locally and uses no live generative AI.

Review the final contents, rights and current [Steamworks Content Survey](https://partner.steamgames.com/doc/gettingstarted/contentsurvey) before submitting. Include the notices supplied with the game in each distribution.

### Stage a local SteamPipe preview

Build the playtest archives with `python3 tools/package.py`. Use the IDs issued to this app in Steamworks. The command below uses fictional numbers and stages Windows and Linux.

```sh
python3 tools/steam.py --app-id 1000 --windows 1001 --linux 1002
```

Include only platforms you plan to test. Add `--macos 1003` with the actual Mac depot ID for a Mac build. Use `--archives` to choose another folder of zip files or `--output` to stage a second build in a fresh directory.

The script checks each archive, copies the game, guide and licenses under `dist/steam/content`, and writes `dist/steam/scripts/app_build_1000.vdf` using the supplied app ID. Each depot maps its own platform directory to the install root. It runs locally without a login. The VDF has `Preview` enabled and leaves the live branch unset. Running that script through SteamCMD with an authorized build account produces a file manifest for inspection. See [Valve’s SteamPipe guide](https://partner.steamgames.com/doc/sdk/uploading) before preparing an upload.

Set the matching OS filters in Steamworks, include the depots in the testing package and check the launch paths against a clean install.

| Platform | Launch path | Current status |
| --- | --- | --- |
| Windows x64 | `ThisBeachSucks.exe` | Unsigned playtest |
| Linux x64 | `ThisBeachSucks.x86_64` | Keep executable permission |
| macOS universal | `This Beach Sucks.app` | Ad hoc playtest. [Apple notarization is required for Steam](https://partner.steamgames.com/doc/store/application/platforms). |

### Save files and optional Auto-Cloud

The game uses [Godot’s default data directory](https://docs.godotengine.org/en/stable/tutorials/io/data_paths.html). Each of `island.sav`, `island2.sav` and `island3.sav` includes the terrain, inventory, pose, sculpture records and progress in space for one beach.

For [Steam Auto-Cloud](https://partner.steamgames.com/doc/features/cloud), test a cross-platform rule with pattern `island*.sav` and recursion off. Use the Windows path as the root with macOS and Linux overrides. Keep the capitalization shown here.

| OS | Root | Subdirectory |
| --- | --- | --- |
| Windows | `WinAppDataRoaming` | `Godot/app_userdata/This Beach Sucks` |
| macOS | `MacAppSupport` | `Godot/app_userdata/This Beach Sucks` |
| Linux | `LinuxXdgDataHome` | `godot/app_userdata/This Beach Sucks` |

This leaves backups, retired saves and machine settings local. The current game shares its save folder between Steam accounts using one OS login. Test account switches, offline conflicts and starting over with a backup present before enabling cloud saves for players.

### Before release

- Verify the name and publishing rights, complete Steamworks onboarding and create the app. Confirm pricing, release dates and required waiting periods with the publishing account.
- Run a clean install through Steam on every advertised platform. Check launch options, upgrades, controller input, saves, ending and uninstall behaviour. Sign builds where appropriate. Verify macOS signing and notarization on a clean Mac.
- Have fresh players start without instructions. Watch for the first sale, whether they can find their excavation again, when they try the long hose and how often they buy upgrades. Test saving and switching between the beach and orbit. Benchmark large collapses on the machines used to set minimum and recommended specs.
- Review store previews and the depot contents. Advertise only tested features. Steam achievements and Steam Cloud are unconfigured. Leave time for [Valve's store and build review](https://partner.steamgames.com/doc/store/review_process) and any fixes.
