# Veloria development progress

**Phase 6 — Sculta landmark pass and device verification.** The archipelago is playable, with 24 atlas landmarks. Physical Android profiling remains open.

## Architecture and changes

- The original 800 m valley still opens from `world/meadow.tscn`. The default entry point is now `world/archipelago/archipelago.tscn`, with a starting trail south of the Buried Blade. Both worlds share the original explorer, rig and animation assets, spring-arm camera, touchscreen controls, climate, photo mode, and atlas components.
- `assets/archipelago/` contains the supplied little-endian 16-bit elevations and unchanged manifest, raw biome IDs extracted from the source PNG, and a derived trail mask. RAW heights matched the 16-bit PNG sample-for-sample. Coordinates are X east and Z south from (0, 0), with an exact 4,000 × 4,000 m extent. The top-down map and six concept images served as references and are separate from the runtime materials.
- `world/archipelago/terrain.gd` splits the source into 256 cells of 250 m. Detailed rendering and collision share one mesh per nearby cell with a two-sample interval. Distant meshes use eight-sample intervals. Both LODs interpolate shared boundary elevations and normals consistently. A worker prepares upcoming detailed mesh arrays while scene and collision resources are created on the main thread. The horizon queues mesh creation in time slices.
- The trail generator uses terrain grades and biome IDs to connect 13 suggested landmark pairs, with locally authored approaches at the Blade, Skyfall, Fallen Monarch, Crystal Hollow, and Tidegate. The two suggested Drowned Temple approaches cross water or steep terrain and are left for traversal through the lake and river. Rebuild the mask with `python3 tools/archipelago_trails.py`.
- All 24 landmarks use their manifest coordinates. The distinct geometry includes the tilted blade, fallen statue, floating islands and waterfall ribbons, fortress towers and arches, two cave vaults, fossil ribs, and the broken ship. Skyfall uses irregular cliff bands with textured, tapered rock and collidable terraces. Reused broadleaf meshes are drawn in cell-level MultiMeshes. Nearby grass and flowers follow the actual mesh surface, filter by biome, grade, and trail, and fade into the terrain palette.
- Water uses sea level 0, the lake at 27 m, and a descending river ribbon. The explorer uses local surface heights for entry, swimming, diving, and exit. Wave color, shoreline foam, and wake and entry rings run in the water shader. On land a held jump now falls before landing. Wall traversal can still deploy the glider. Grounded crouch and crouch walking use a smaller capsule with a headroom check when standing.
- Low, Medium, and High adjust vegetation reach, shading budgets, and Android resolution targets. Android resolution falls in steps under load. The archipelago stores atlas discoveries separately from the original valley.

## Buried Blade and Skyfall Isles

- The Blade has a ring pommel, wrapped grip, branching gold inlay, draped ivy and two moving streamers. Standing stones share its rune. The southern routes meet on the meadow trail and atlas travel lands 7.5 m south of the blade to clear the steel.
- Skyfall has five sloped, collidable terraces with ruined arches, a hanging standard and four cascades. The western approach passes through an ivy-covered gate near (994, 527). The sheltered grass follows the snow biome's original elevation. The distant alpine skyline is part of the sky shader.
- Rebuild the sword, sentinel, gate and standard with `python3 -B tools/sculpt_highlands.py /path/to/sculta` using Sculta 0.4.7, NumPy and SciPy. Run `godot --headless --import` after generation. The four GLBs include baked vertex colors and use Godot's imported mesh LODs.

## Fallen Monarch and Crystal Hollow

- `tools/sculpt_sites.py` authors the two landmarks, buttress roots and weathered stone with [Sculta 0.4.7](https://github.com/wrong-nebula/sculta/releases/tag/v0.4.7). Run `python3 tools/sculpt_sites.py /path/to/sculta` with NumPy and SciPy, then `godot --headless --import`. Optional trailing names are `monarch hollow roots stone`. The GPL-3.0 CLI runs offline. The game loads the four finished GLBs in `assets/archipelago/`.
- `tools/sculta_mesh.py` checks Sculta’s solids, packs their transforms, bakes crevice shading and projects folded ivy leaves onto the surfaces. The editable Sculta-Pipe parts and verification logs go in ignored `build/sculpt/`. Each assembled landmark uses one indexed surface. The Monarch has 35,984 triangles at full resolution and the entrance has 18,194, before imported LODs.
- `world/archipelago/sanctuaries.gd` places a continuous sculpted face, gilt crown, layered armor and jointed hand at G. At D, a taller rock vault with recessed diamond pillars frames the original walkable chamber. The shallow decorative stream flows outward between slope-aligned rocks. Both sites retain their manifest locations and use simplified collision. The sea cave is separate.
- The two groves mix mature trees, instanced roots and ferns. `world/botanical.gdshader` varies trunk curvature, flare and crown shape together on archipelago broadleaves. The original valley retains its old shapes.

## Reference art pass

- The archipelago uses a warmer broadleaf and bark palette, dedicated alpine conifers, mixed flower drifts, and instanced mossy rocks. Near grass reuses the original Sculta-authored curved blades. The distant mesh keeps the same placement with less geometry. Ground color blends into vegetation and leaves a locally worn sandy bed around the wreck.
- Buried Blade has a torn streamer and rougher standing stones. Skyfall has planted terraces and an approach arch below the floating islands. Tidegate adds arrow slits, stone approaches, buttresses, and banners. Wreckers Cove has a shaped plank hull, rigging, a walkable deck, and torn canvas. The two coastal sites follow their separate positions in the technical manifest.
- The field journal now shows discovery progress and acknowledges completion when the explorer charts the last of the 24 manifest landmarks. Existing discovered names continue to count.

## Landscape pass

- The streamed terrain uses linear colors and the same bilinear trail coverage as vegetation. Brush strokes, gravel, stone fissures and snow breakup share a mipmapped tile. Rebuild with `python3 tools/ground_detail.py` using NumPy, SciPy and Pillow. The world pack heights, collision triangulation and landmark coordinates stayed unchanged.
- `world/archipelago/vegetation.gd`, `plant_meshes.gd` and `grass.gdshader` add layered narrow grass from the existing Sculta tuft, clumped wildflowers, fern beds, split boulders, denser groves, stepped conifer branches and opaque distant broadleaf crowns. The archipelago sets the standing camera 40 cm higher and folds nearby grass for slope clearance. The original valley keeps its previous camera and grass shader.
- Sunlight, foliage shading, sky and aerial perspective are tuned separately for the islands. The Monarch has reflected light, the Hollow has darker cave flooring and additional vines, and Skyfall has weathered ledges and continuous waterfalls. Tidegate has detailed towers and the wreck has a swung yard and a torn sail. Route review identified and cleared trees on the spawn and wreck paths.

## Verification

- Godot 4.8 imported and booted the project. All 122 checks across seven suites in `tests/` passed, including Blade fast travel, the Skyfall gate walk and a physics landing on each terrace. High preset gameplay captures used the Mobile renderer at 1440 × 810 on Mesa llvmpipe.
- `/workspace/veloria-reviews/carving/` has four matched High third-person captures in each of `before/` and `after/`. See `side-by-side.jpg` for close views, `approaches.jpg` for the trails, and `reference.jpg` for the supplied concepts. Earlier six-site review in `/workspace/veloria-reviews/landscape/`. Run `bash /workspace/.veloria-tools/carving/review.sh next` for a new capture set, and `bash /workspace/.veloria-tools/carving/tests.sh` for the suites.
- Desktop Mesa llvmpipe, Forward Mobile, 1600 × 900. Visible draw calls on the Monarch trail changed from 304 to 306, with 664k to 697k primitives. The Hollow trail changed from 184 to 183 draws and 445k to 456k primitives. These are single views, with extra geometry and no verified frame rate gain.
- `build/Veloria-carving.apk` is an ARM64 debug build. APK v2 signature, alignment, manifest and ZIP checks passed. It contains all four Sculta scenes and byte-identical project map data. Godot logged a shutdown error querying the ADB editor setting after export completed.
- The landscape still differs from the concepts in cliff silhouettes, sculptural detail, tree shapes and light scattering. The supplied map places Skyfall on snow and locates the wreck and fortress separately. No physical Android frame rate or thermal measurements are available.

## Continue here

- Refine remaining reference-facing art, particularly distant silhouettes, fine stone relief, foliage layering, and landmark-to-landscape transitions. Tune the new forest LOD handoff and add distant landmark meshes where device measurements show a benefit. Compare each refinement with its source concept at matching camera heights.
- Playtest every discovery route and shore exit, especially the river delta, submerged temple, floating island landings, and smaller offshore islands. Complete authored routes, varied interiors, and region-specific discoveries where the first pass uses simple geometry.
- Profile frame times, memory, streaming spikes, and touch input on a low-end Android phone and a capable Android phone using all three presets. Tune for the 30/60 FPS targets with those measurements. Verify the 16-bit source at full geometric density where extra detail improves nearby terrain.
- The external Windows animation folder was unavailable in the Linux cloud workspace. Inspect those clips for skeleton compatibility if the assets become available.
