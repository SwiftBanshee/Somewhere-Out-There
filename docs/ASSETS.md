# Asset Strategy

## Right now
Everything you see is generated from code or built from Godot's built-in shapes:
- `scripts/world/mesh_kit.gd` - builds flat-shaded, coloured low-poly meshes (trees, rocks, houses)
- `assets/materials/*.tres` - the colour palette. Change `wood.tres` and every wooden thing changes.
- `scripts/autoload/sound_bank.gd` - all sounds are synthesised.

No third-party assets are included, so there is nothing to credit or license yet.

## Recommended free sources (when we want more detail)
All of these are **CC0** (public domain - free for commercial use, no credit required,
though crediting is nice). They match our low-poly style and import straight into Godot (.glb/.gltf).

| Source | Good for |
|---|---|
| Kenney.nl (e.g. "Nature Kit", "City Kit", "Furniture Kit", "Animal Pack") | Props, furniture, modular buildings |
| Quaternius.com (e.g. "Ultimate Nature", "Animated Animals", "Universal Animation Library") | Rigged animated characters & animals, nature |
| KayKit (kaylousberg.itch.io) | Characters, furniture, adventure props |
| Poly Pizza (poly.pizza) - filter by CC0 | Individual models |
| Kenney audio packs, freesound.org (filter CC0) | Sound effects |

**Manual step for you (when we get there):** downloading needs your OK in a browser - I'll name
the exact pack and where to unzip it.

## Rules
1. Only CC0 or clearly commercial-friendly licences. No ripped game assets.
2. Record every imported asset in `assets/CREDITS.md` (name, author, licence, URL).
3. Put files in `assets/models/<pack_name>/`, `assets/textures/`, `assets/audio/`.
4. If something can't be sourced, keep a clean placeholder - never a broken reference.
