# Aworld architecture

## Agreed design

| Decision | Direction |
| --- | --- |
| Visual style | Low-poly |
| Terrain | Heightmap, not voxels |
| World | Fixed finite world; 1 × 1 km initially |
| Geography | Mixed rural and urban |
| Time period | Modern |
| Engine | Godot 4 |
| Language | GDScript |
| Dependencies | Engine-native first, no third-party frameworks |
| Workflow | Linux, Git and Codex; visual inspection using Godot |

## v0.1 technical choices

One Godot unit equals one metre. Y is up, X/Z are the horizontal world plane. The finite terrain spans -500 to +500 m on each horizontal axis. A 4 m sampling interval and 100 m terrain tile size are initial prototype choices; all tiles are loaded at startup. There is no runtime chunk streaming. The edge is a hard movement boundary, not an infinite world.

```
seed
  -> WorldGenerator
      -> WorldData: elevations, lake location, spawn, prop placements
          -> TerrainRenderer: flat-shaded mesh and matching static collision
          -> SceneryRenderer: native low-poly mesh batches and simple collisions
  -> Player + overview camera + HUD
```

### Generation

- WorldData is plain in-memory data and performs triangle-aware terrain-height queries; it creates no scene nodes.
- WorldGenerator uses seeded FastNoiseLite and a local random-number generator. A lake basin and mild noise produce a starting environment appropriate for future settlements and roads.
- Props are jittered grid samples, filtered by terrain slope, height, vegetation noise and spawn clearance.
- Each world can be reproduced by its seed using the same generator version and engine/noise behavior. Do not promise identical output across changed algorithms or engine versions.
- Future persistence should store generator version, seed, all generation settings and changes, not every rendered object.

### Presentation

- TerrainRenderer consumes sampled heights, creates flat-shaded per-triangle colors with correct upward normals, and generates collision from the same mesh. Tiles are only spatial partitions for now.
- SceneryRenderer consumes typed prop placement dictionaries. Native primitive meshes are temporary; batched visual instances and static collision groups keep repeated geometry inexpensive.
- Water is a single level surface, not a fluid simulation.
- Player controller and camera do not participate in generation. Main coordinates generation, presentation, and seed changes.
- Regeneration destroys the old generated scene and resets the player.

## Asset policy

Do not start by importing multiple asset packs. First establish the terrain and generator's requirements, then select a coherent low-poly style. Prefer existing CC0 or otherwise appropriately licensed models (record source and license); do not purchase or introduce assets automatically. Prefer glTF for imported meshes.

A future catalogue can define semantic ID, model path, category, dimensions in metres, orientation, pivot, collision policy, visual variants, and optional modular connection points. Generation refers to semantic IDs, not artist-specific filenames. Rendering resolves those IDs. No imported models are included in v0.1.

## Planned progression

| Milestone | Scope |
| --- | --- |
| 0.1 | Finite terrain, basic water and temporary low-poly scenery, FPS and overview |
| 0.2 | Terrain/biome refinement, configuration and first curated asset collection |
| 0.3 | Asset catalogue, placement rules and environmental detail |
| 0.4 | Modern rural roads, settlement site selection and street layout |
| 0.5 | Procedurally assembled modern buildings, plots and urban blocks |
| 0.6 | Generator UI with seed and parameter controls; map inspection and exploration |
| 0.7 | Versioned persistence and manual world edits |

Later generation stages should consume the outputs of earlier stages: terrain and environment, settlement suitability, roads, parcels/buildings, then detail. Reserve roads and plots before scattering conflicting props.

No NPCs, combat, inventory, vehicles, multiplayer, destructible terrain or detailed interiors until there is a demonstrated need. Don't introduce streaming or advanced terrain frameworks merely because they exist. This is a world generator first, not a game with a fixed narrative or mechanics.

## Future AI characters

Tracked in [GitHub issue #1](https://github.com/Arnbargler/Aworld/issues/1). Aworld should eventually support one or more AI-controlled inhabitants, with distinct personalities, memories, goals, dialogue and validated interactions.

Godot remains responsible for authoritative world state, navigation, movement, physics and animation. A configurable local LLM service (initially Colossus with llama.cpp) handles dialogue and occasional decisions asynchronously through a small structured perception/action interface. The game must remain usable without the inference server. Multiple characters may share one model, with separate context and bounded requests. Voice interaction via Whisper.cpp and Piper is optional later work.

Design stable IDs, versioned state and navigable locations into the world as they become relevant, but do not implement NPCs or adopt AI frameworks during early terrain generation milestones. Implement a single-character prototype after the world foundation is ready; expand only after testing.

## Validation

Run the smoke test in a headless Godot instance before commits. On Thinker, use a visual test: inspect the default terrain from both cameras, walk uphill and downhill, enter and leave the lake area, test collisions, regenerate several seeds, and inspect FPS and the visual style. Record concrete problems rather than building more systems blindly.
