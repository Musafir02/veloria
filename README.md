# Veloria

A third-person exploration game for Android built with Godot 4.8. Explore Verdant Valley, a 500 × 500 m landscape. Start on the ridge, follow the downhill trail to the windmill fork, cross the wooden bridge and climb to the fort. The outer loop crosses the river at two shallow fords. Look southeast for the pond.

Phase 4 connects Mirrorlake to the river west of the bridge. Take the left fork downhill, pass the windmill on its south side and follow the trail to the wooden dock. Swim across the lake to the waterfall or head west to the golden tree on the island. Android renders the 3D scene at 75% of each screen dimension with MSAA disabled. The HUD stays at native resolution.

Deep water automatically switches the explorer to surface swimming. Stop moving to tread water. Swim toward a shallow bank to walk out. You can swim between the bridge supports. The snow peaks beyond the coast are scenery. The upper-left counter displays the local frame rate.

Open project.godot in Godot 4.8 and press F5. The first import builds the six FBX files in assets/hero. The playable model comes from Idle.fbx. The other five files supply animation clips.

| Action | Desktop | Touch |
| --- | --- | --- |
| Move | WASD or arrows | Left stick |
| Walk | Hold Ctrl | Push stick partway |
| Sprint | Hold Shift | Tap double chevron to toggle |
| Jump | Space | Tap up arrow |
| Swim faster | Hold Shift | Toggle double chevron |
| Swim burst | Space while moving | Tap up arrow while moving |
| Orbit | Hold left mouse and drag | Swipe right side |

## Project layout

- player/ owns the physics body, orbit camera and in-place animation clips.
- input/ translates desktop and touch input to movement, look and jump.
- world/valley.gd samples one height grid for visuals, props and terrain collision.
- world/landmarks.gd and groves.gd batch structures and vegetation using pieces.gd.
- world/waterways.gd builds the waterfall, spray, lily pads and a water depth and current texture from the terrain.
- player/swim.gd generates stroke and treading clips from the character skeleton.
- world/grass.gd reuses overlapping tiles within a moving 5 × 5 grid.
- assets/nature/terrain.png stores grass, path and cliff detail in RGB order. The brush texture stores broad noise, leaf strokes and bark grain. These two mipmapped masks use linear sampling. The leaf silhouette uses alpha coverage.
- ui/ displays the frame rate.
- tests/ checks movement, animation transitions, touch input and camera collision.

## Local checks

Run from the repository root with Godot 4.8 on PATH.

```sh
godot --headless --import
godot --headless --fixed-fps 60 -s tests/exploration.gd
godot --headless --fixed-fps 60 -s tests/routes.gd
godot --headless --fixed-fps 60 -s tests/water.gd
```

## Android debug build

Install matching Godot export templates and configure the Android SDK, Java and debug signing in Editor Settings. Create the build directory before exporting.

```sh
godot --headless --export-debug Android build/Veloria.apk
```

The preset targets ARM64. Generated builds, editor caches and local credentials stay outside Git.
