# Aworld

A seed-based procedural 3D world generator and first-person explorer, built in Godot 4. The long-term goal is a modern, low-poly world with rural landscapes and urban settlements, not a particular game genre.

## v0.1 — Terrain Explorer

- Fixed, finite 1,000 × 1,000 metre world centered on the origin.
- Deterministic heightmap, lake, hills and low-poly terrain.
- 4 m terrain sample spacing (251 × 251 samples); 100 static 100 × 100 m terrain tiles.
- Seeded trees and rocks with simple collisions, generated from native meshes.
- Walk, sprint, jump, look around, respawn and toggle an overhead camera.
- Regenerate the world on demand by advancing the seed.
- No external plugins, frameworks, asset packs or accounts.

This is a prototype of the terrain and exploration foundation. There are no settlements, roads, buildings, NPCs, vehicles, or persistent edits yet. Water is visual only; there is no swimming or underwater rendering system. The low-poly scenery is temporary and will eventually be replaced or augmented with a curated asset catalogue.

## Run on Linux

Install a standalone **Godot 4.5 or newer** editor, then clone the repository.

```sh
git clone https://github.com/Arnbargler/Aworld.git
cd Aworld
godot --path .
```

If your executable is named `godot4`, substitute that name. Alternatively, import `project.godot` into the Godot Project Manager, then press **F6** to run the open main scene or **F5** to run the project.

The project uses the Compatibility renderer initially to minimize driver and hardware dependencies. All terrain and scenery are created when the project runs, so the editor's static scene is intentionally sparse.

Optional seed (a signed 32-bit integer):

```sh
godot --path . -- --seed=12345
```

## Controls

| Input | Action |
| --- | --- |
| WASD | Move in first-person mode |
| Mouse | Look around |
| Shift | Sprint |
| Space | Jump (prototype uses hold-to-repeat) |
| Tab | Switch between overhead and first-person views |
| R | Generate the next seed |
| T | Return to the current world's spawn |
| Esc | Release the mouse |
| Click | Recapture the mouse in first-person mode |

The HUD shows the seed, FPS and player position.

## Tests

```sh
godot --headless --path . --script res://tests/smoke.gd
```

The test covers deterministic terrain and prop placement, map bounds and sampling, safe spawn and lake across multiple seeds, scene initialization, terrain collision, player grounding, overview camera switching, and regeneration without old terrain remaining. Tested with Godot 4.8 in a headless environment; visual and interactive validation on desktop Linux is still pending. Godot 4.5 is the intended minimum, not separately tested yet.

## Design

See [architecture and roadmap](docs/ARCHITECTURE.md). Keep generation independent of rendering and gameplay. Introduce assets, extensions and dependencies only when they solve a specific problem.
