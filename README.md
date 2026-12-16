# Veloria

A third-person exploration game for Android built with Godot 4.8. Phase 1 is a small movement test island. The stone gate tests camera obstruction, the steps test jumping, and the outer slopes test ground contact. Entering deep water returns the explorer to spawn.

Open project.godot in Godot 4.8 and press F5. The first import builds the six FBX files in assets/hero. The playable model comes from Idle.fbx. The other five files supply animation clips.

| Action | Desktop | Touch |
| --- | --- | --- |
| Move | WASD or arrows | Left stick |
| Walk | Hold Ctrl | Push stick partway |
| Sprint | Hold Shift | Tap double chevron to toggle |
| Jump | Space | Tap up arrow |
| Orbit | Hold left mouse and drag | Swipe right side |

## Project layout

- player/ owns the physics body, orbit camera and in-place animation clips.
- input/ translates desktop and touch input to movement, look and jump.
- world/ builds the test island from a fixed seed.
- tests/ checks movement, animation transitions, touch input and camera collision.

## Local checks

Run from the repository root with Godot 4.8 on PATH.

```sh
godot --headless --import
godot --headless --fixed-fps 60 -s tests/exploration.gd
```

## Android debug build

Install matching Godot export templates and configure the Android SDK, Java and debug signing in Editor Settings. Create the build directory before exporting.

```sh
godot --headless --export-debug Android build/Veloria.apk
```

The preset targets ARM64. Generated builds, editor caches and local credentials stay outside Git.
