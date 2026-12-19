# Veloria

Veloria is a third-person exploration game for Android built with Godot 4.8. The default scene starts on the approach to the Buried Blade in a 4 × 4 km archipelago. Explore the manifest's landmarks, discover locations in the atlas, and swim between islands. The graphics menu offers Low, Medium, and High presets. See [VELORIA_PROGRESS.md](VELORIA_PROGRESS.md) for the implemented world systems and verification status.

## Original valley

![Gliding from Verdant Valley toward Stonefort in photo mode](.github/verdant-valley.png)

Run `godot res://world/meadow.tscn` to play the original 800 × 800 m valley. Start on the ridge, follow the downhill trail to the windmill fork, cross the wooden bridge and climb to the fort. The outer loop crosses the river at two shallow fords. Look southeast for the pond.

From spawn, run right over the fence and low stone hurdle. Hold jump while pushing into the tall bannered wall to climb onto the top. Turn toward the valley and jump between the flags to glide. For a wall run, jump alongside either long face and keep moving parallel to it.

Mirrorlake connects to the river west of the bridge. Take the left fork downhill, pass the windmill on its south side and follow the trail to the wooden dock. Swim across the lake to the waterfall or head west to the golden tree on the island. Android renders the 3D scene at 68% of each screen dimension with MSAA disabled. It drops to 56% under sustained load. The HUD stays at native resolution.

Deep water automatically switches the explorer to surface swimming. Stop moving to tread water. Swim toward a shallow bank to walk out. You can swim between the bridge supports. Follow the northern path past Stonefort to climb Frostcrown Peaks. The upper-left counter displays the local frame rate.

West of the lake, Whisperwood gives way to the Ancient Kingdom. Walk through the library under the ruins to find the buried streets. Head east to ride the Skyreach updrafts or south to dive around the Azure Coast islands. Weather changes over an 18-minute day. Exploration is optional, with unlimited sprint, climbing and flight time.

Approach a lookout to unlock travel from the field journal. The map uncovers nearby terrain and remembers visited places in `user://atlas.cfg`. Temple inscriptions stay in the journal. Photo mode pauses gameplay, lets you aim by dragging and saves a clean PNG in the Godot user data directory.

Open project.godot in Godot 4.8 and press F5. The first import builds the six FBX files in assets/hero. The playable model comes from Idle.fbx. The other five files supply animation clips.

| Action | Desktop | Touch |
| --- | --- | --- |
| Move | WASD or arrows | Left stick |
| Walk | Hold Ctrl | Push stick partway |
| Sprint | Hold Shift | Tap double chevron to toggle |
| Jump / double jump | Space, again in air | Tap up arrow again in air |
| Slide while running | C | Tap down arrow |
| Crouch / crouch walk | Hold C on land | Hold down arrow on land |
| Dive / surface | Hold C / release | Hold down arrow / release |
| Map, journal and travel | M | Atlas |
| Photo mode | P, drag to aim, scroll to zoom | Photo, drag to aim |
| Sit or stand by a bench | E | Sit / Stand |
| Advance three hours near a bench | T | Wait |
| Vault | Run into a low obstacle | Push stick fully toward it |
| Climb | Hold Space and move into the wall | Hold up arrow and push toward wall |
| Wall run | Hold Space and move along the wall | Hold up arrow and push parallel |
| Glide | Hold Space while falling, steer with WASD | Hold up arrow while falling, steer with stick |
| Release wall or glider | Release Space | Release up arrow |
| Swim faster | Hold Shift | Toggle double chevron |
| Swim burst | Space while moving | Tap up arrow while moving |
| Orbit | Hold left mouse and drag | Swipe right side |

## Project layout

- player/ owns the physics body, orbit camera and in-place animation clips.
- input/ translates desktop and touch input to movement, look and jump.
- world/valley.gd samples one height grid for visuals, props and terrain collision.
- world/landmarks.gd and groves.gd batch structures and vegetation using pieces.gd.
- world/waterways.gd builds the waterfall, spray, lily pads and a water depth and current texture from the terrain.
- player/traversal.gd checks wall contact, ledge clearance and glide speed.
- player/poses.gd builds swimming and traversal clips from the character skeleton.
- world/grass.gd reuses overlapping tiles within a moving 5 × 5 grid.
- assets/nature/terrain.png stores grass, path and cliff detail in RGB order. The brush texture stores broad noise, leaf strokes and bark grain. These two mipmapped masks use linear sampling. The leaf silhouette uses alpha coverage.
- world/atlas.gd sets the regions and landmark coordinates. world/sites.gd builds their architecture.
- world/climate.gd drives the sun, fog and weather. world/soundscape.gd mixes the original regional scores and effects in assets/sound/.
- ui/ displays the frame rate, field journal and map.
- tests/ checks movement, animation transitions, touch input and camera collision.

## Archipelago forests

The default islands stream procedural oak and pine groves from 58 m cells. `world/archipelago/oak.gd` builds three broadleaf forms and a mature veteran, using `oak_bark.gdshader`, the two-tile `oak_foliage.svg` leaf atlas and `oak_leaf.gdshader`. `world/archipelago/plant_meshes.gd` draws the distant opaque silhouettes with `canopy.gdshader`. Near and far MultiMeshes share measured custom bounds and a contiguous visibility range, with occlusion culling enabled. Android builds at most one new tree cell per frame, and `Oak.Detail` lowers tree LOD bias when render scale falls under load. Low, Medium and High presets vary tree density and reach.

## Valley vegetation

The ridge, windmill fork and bridge use the models listed in [meadow credits](assets/meadow/Credits.txt). The asset packs are already included. The trail uses fixed tree positions and seeded understory clusters in `world/botanical.gd`. Flower and shrub groups are culled in 20 m sections. The surrounding grass is streamed separately in `world/grass.gd`.

The meadow uses an original 12-blade tuft modeled with [Sculta 0.4.7](https://github.com/wrong-nebula/sculta/releases/tag/v0.4.7). The near and far meshes are checked in. To rebuild them, run `python tools/meadow.py path/to/sculta` from the project root. This regenerates `tools/meadow.sculta`, exports solid sheets and derives double-sided grass strips for Godot.

## Local checks

Run from the repository root with Godot 4.8 on PATH. The seven headless suites cover 128 checks.

```sh
godot --headless --import
godot --headless --fixed-fps 60 -s tests/exploration.gd
godot --headless --fixed-fps 60 -s tests/routes.gd
godot --headless --fixed-fps 60 -s tests/water.gd
godot --headless --fixed-fps 60 -s tests/traversal.gd
godot --headless --fixed-fps 60 -s tests/atlas.gd
godot --headless -s tests/foliage.gd
godot --headless --fixed-fps 60 -s tests/archipelago.gd
```

The remaining two suites need a rendering context and add 80 checks (208 total). Run `tests/tree_culling.gd` in a window; `--headless` skips its draw, occlusion and LOD checks.

```sh
godot --path . --resolution 1440x810 --position -3000,-2000 --fixed-fps 60 --audio-driver Dummy --script res://tests/ground_cover.gd
godot --path . --resolution 1440x810 --position -3000,-2000 --fixed-fps 60 --audio-driver Dummy --script res://tests/tree_culling.gd
```

## Android debug build

The Android preset uses Gradle with matching Godot Android build templates, Android SDK 36, Build Tools 36.1, and a full JDK. Configure the SDK, JDK, and debug signing in Editor Settings. Install the Android build template through the Godot Project menu or pass `--install-android-build-template` during the first export. Create the build directory before exporting.

```sh
godot --headless --export-debug Android build/Veloria.apk
```

The preset targets ARM64. Generated builds, editor caches and local credentials stay outside Git.
