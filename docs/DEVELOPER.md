| `--gardentest` | Through the real placing flow: a picnic table can go out in the farm garden, an armchair can't. Prints GARDENTEST: PASS. Add `--gardenwalk` to also watch a friend walk out and sit (slow) |
| `--garden` | Lay out a furnished garden east of the farmhouse (screenshots; try `--hour=19.7 --cam=107,5,33 --look=107,1.5,22`) |
| `--chatsave` | Two villagers mid-conversation are snapshotted, scattered and resumed (both orders); they must be talking again where they were. Prints CHATSAVE: PASS |
| `--croptest` | Every crop grows and harvests into a real item, recipes use known items, leeks stay quick in winter, bed colours apply. Prints CROPTEST: PASS |
| `--talkwall` | With `--talk=<id>` (and `--thirdperson`): back up against the wall first and report whether the conversation camera went face to face |
| `--bondtest` | Friendship check: gift falloff, birthdays, Friend/Good-friend keepsakes, bond data for every villager, save round-trip. Prints BONDTEST: PASS |
| `--friends` | Meet everyone with friendships spread from new to Good friend (journal screenshots, try with `--pause=Notes`) |
# Somewhere Out There - developer notes

How the project is put together, where things live, and the test and screenshot flags. For playing, see the main [README](../README.md).

## How the project is built

Written in **GDScript** with Godot 4.7, the Forward+ renderer and **Jolt** physics. No plugins.

### Global managers (always running)
| Name | What it does |
|---|---|
| `Settings` | Controls and player settings (saved to disk) |
| `EventBus` | A shared "radio channel" systems use to talk without knowing about each other |
| `TimeManager` | The world clock: hours, days, when lights come on. Villager schedules run off it |
| `DiscoveryManager` | Secrets found and places discovered |
| `SoundBank` | Generates every sound effect from code |
| `Story` | The main story, favours, odd jobs, town projects, town spirit, farm beds and your stall (all defined in `data/story/story.json`) |

**Dialogue:** `DialogueBank` (`scripts/npc/dialogue_bank.gd`) picks lines from `data/dialogue/<villager>.json`
by condition (`"if": "rain,friend,!done:lights"`), prefers more specific lines, fills in names and skips
anything said recently. `_town.json` holds lines everyone shares and villager-to-villager chats. The world
side of the story (the board, farm beds, your stall, project changes) is `scripts/story/revival_world.gd`.
| `Music` | Composes gentle music as you play, from a few synthesised instruments; moods in its `MOODS` table |
| `Weather` | Clear, cloudy, rain or fog, and how strongly; everything else reads it (sky, rain, villagers, animals, fish) |
| `DevTools` | Testing helpers (screenshots, self-tests); does nothing during normal play |

### The interaction system
To make anything interactive, add a child node with one of these scripts to a physics object:

| Component | What it does |
|---|---|
| `Interactable` | The base: shows a prompt and runs when you press E. Can unlock a secret |
| `Openable` | Lids, drawers and cupboard doors that open and close (items inside travel with them) |
| `Switch` | Levers, valves and buttons that control other objects |
| `Breakable` | Smashes into pieces on a hard hit, and can drop something |
| `Carryable` | Pick up, carry, drop and throw. Has an `item_id` so it can be used on things |
| `ItemReceiver` | "Use an item on me": lists the items it accepts and what happens |
| `Door` | Hinged door with optional lock, key and opening hours |
| `Seat` | Something to sit on (the player and villagers both use these) |
| `Readable` | Notes, signs, letters |
| `MessageInteractable` | A short message: talk to the scarecrow, knock on a locked door... |
| `LightSwitch`, `Bed`, `Radio`, `Bell` | Special behaviours |

### The world: handcrafted plus procedural
- **Terrain**: towns, hills, lakes, roads and footpaths are listed by hand in the Inspector.
  Noise adds natural bumps, and you can press **Rebuild Terrain** to preview changes.
- **Nature**: scatters thousands of trees, rocks, grass tufts and flowers, keeping clear of roads,
  water and buildings. Uses MultiMesh chunks so it's cheap to draw.
- **Building**: a house generator. Set the size, colours, door lock, key, opening hours and sign, and it rebuilds instantly.
- **Cave**: a walk-in rock cave generator.
- **GroundSnap**: anything placed inside one of these drops onto the ground when the game starts.

### Villagers
| Piece | What it does |
|---|---|
| `NPCProfile` (`data/npcs/*.tres`) | Who a villager is: look, personality, home, job, schedule, relationships, dialogue |
| `NPC` | Their body: appearance, walking, doors, sitting, speech bubbles, memory of you, gifts |
| `NPCBrain` | Their mind: follows the schedule and picks activities by personality and needs |
| `NPCManager` | Shared knowledge: walking routes, places to go, who likes whom |
| `POI` | A place villagers use: a fishing spot, a shop counter, a stargazing point... |
| `TownEvents` | Plans each day's event (market, lost dog, power cut, Lantern Night, the Visitor) and runs it |

### Wildlife
| Piece | What it does |
|---|---|
| `Species` (`scripts/wildlife/species.gd`) | One table describing every animal (speed, how shy, what it eats, when it sleeps) plus their code-built bodies |
| `Animal` | One script for every animal: wander, flee, eat, follow, sleep, fly... and trust, friends and pets |
| `AnimalInteract` | Pressing E on an animal: pet, feed from your hand, adopt, stay / come along |
| `Wildlife` | Places the animals, keeps the field guide, restocks carrots and bread each morning |

To add a new animal: add an entry to `Species.DATA`, give it a body in `Species.build_visual`, and list it in `Wildlife.SPAWNS`.

### Regions and pastimes
| Piece | What it does |
|---|---|
| `Terrain.valleys` | The map is a set of valleys; everywhere else rises into mountains, except where a road cuts a pass. Add a valley and a road to grow the world |
| `BrindleCove` (`scripts/regions/brindle_cove.gd`) | Builds the seaside village from lists: houses, furniture, the lighthouse, jetty, boats, villagers, their places and walking routes |
| `RegionStreamer` | Puts far-away places to sleep and wakes them as you approach (add a line to its `REGIONS` list for each new area) |
| `Pastimes` | The Route 0 bus, your bicycle, flat stones on the shores, Nell's fish counter |
| `Bicycle`, `flat_stone.gd`, `bedroll.gd` | Riding, stone skipping and sleeping out |

### Progress and saving
| Piece | What it does |
|---|---|
| `Progress` (autoload) | Coins, the bag, skills, homes, furniture and outfit. Its tables (`ITEMS`, `FURNITURE`, `HATS`, `JACKETS`) are what Mabel's shop sells |
| `SaveGame` (autoload) | Writes everything to `savegame.json` in Godot's user folder and puts the world back when you Continue |
| `Homes` | Claiming and buying homes, placing and packing up furniture, the shop counter |
| `BagUI`, `ShopUI` | The bag (I) and Mabel's shop windows |

The save file lives at `%APPDATA%\Godot\app_userdata\Somewhere Out There\savegame.json` on Windows. Delete it to start completely fresh.

### Exploration
| Piece | What it does |
|---|---|
| `Collectible` | A flower, postcard or stone you can add to your collection |
| `Exploration` (`scripts/exploration/exploration.gd`) | Lists every collectible and where it is, builds the new hidden places, runs the mystery's second chapter |
| `WildFinds` | Picks six small discoveries at random quiet spots each new game (`--seed=N` makes it repeatable for testing) |

To add a collectible: name it in `DiscoveryManager.COLLECTIONS`, then add a line with its position to the lists at the top of `exploration.gd`.

Schedules are plain text, for example:
```
"8-18 work"
"18-21 socialize:3 sit@lake:2"
```

### Co-op ready (later)
Input, camera, carrying and interactions are separate pieces, and every interaction knows
*who* triggered it. That keeps the door open for adding co-op multiplayer later.

---

## Project structure

```
project.godot            Engine settings, global managers, physics layers
README.md                This file
assets/
  materials/             The colour palette shared by everything (.tres)
  shaders/               Sky, water and grass shaders
  models/ textures/ audio/   Empty for now, for future imported assets
  CREDITS.md             Credits for any third-party assets
data/
  npcs/                  One file per villager
  dialogue/              What each villager says, and when (plus _town.json for everyone)
  story/story.json       Chapters, favours, odd jobs, town projects, town spirit stages
docs/
  ROADMAP.md             Detailed milestone checklist
  DEVLOG.md              Development history, decisions and bugs fixed
  ASSETS.md              Where free assets will come from, and the rules
  SPOILERS.md            Every secret explained (spoilers!)
  screenshots/
scenes/
  main_menu/             Title screen
  world/world.tscn       The world: the handcrafted layout lives here
  player/                The player character and camera
  npc/                   The villager scene
  props/                 Every reusable object (crate, bench, lamp, well, campfire...)
scripts/
  autoload/              Global managers
  player/                Movement, camera, animation, aiming and carrying
  interaction/           The interaction components
  npc/                   Villager body, brain, manager, places, talking
  exploration/           Collectibles, hidden places, small procedural finds, the mystery
  progress/              Homes and furniture placement
  story/                 The world side of the story: town board, farm beds, your stall, projects, finale
  regions/               Brindle Cove and region streaming
  activities/            Bus, bicycle, stone skipping, bedroll
  wildlife/              Animals: species data, behaviour, interactions, spawning
  world/                 Terrain, nature, buildings, cave, day/night, water...
  props/                 Behaviour for special props
  ui/                    HUD, menus, dialogue window, theme
```

**Physics layers:** 1 World · 2 Player · 3 Props · 4 Creatures · 5 Triggers · 6 NPCs

---

## Art, audio and assets

- **Style:** polished, stylised low-poly. The world is flat-shaded and built from coloured shapes in code
  (`scripts/world/mesh_kit.gd`); characters (player and every villager) use the Quaternius CC0
  *Ultimate Animated Character Pack* so they share proportions, materials and animations.
- **Light:** `DayNightCycle` blends four moods (night, twilight, golden hour, day) by the sun's height and publishes
  shader globals (`sky_top_color`, `sky_horizon_color`, `sun_light_dir`, `sun_light_color`, `daylight`, `wind_strength`,
  declared in `project.godot`) that the sky, water, grass, foliage and light-shaft shaders in `assets/shaders/` all share.
- **Sound:** every sound effect and ambient loop is generated from code (`SoundBank`).
- **Third-party assets:** CC0 only, listed in `assets/CREDITS.md`. The art direction and the optional
  download list (more bodies from the same character pack, so each villager gets their own outfit)
  are in `docs/ASSETS.md`.

---

## Developer tools and testing

The game can be launched straight into the world with test options (run from this folder):

```
godot --path . -- --world --hour=21
```

| Option | Effect |
|---|---|
| `--world` | Skip the title screen |
| `--hour=H` | Start at a given hour |
| `--pos=x,z` | Start at a position |
| `--shot=file.png` | Save a screenshot and (with `--quit`) exit |
| `--selftest` | Run the automatic test: carrying, placing, throwing, doors, containers, switches, fishing, cooking, breaking, dragging, gifts, dialogue |
| `--use=path/to/Interactable` | Use something (pull a lever, open a chest) before taking a screenshot |
| `--npcday=24 --timescale=20` | Fast-forward a whole day and print what every villager does each hour |
| `--talk=mabel` | Open a conversation with a villager |
| `--event=festival,lost_dog` | Force today's town events (market, lost_dog, power_cut, festival, visitor) |
| `--storytest` | Run the story test: chapters, favours, jobs, projects, farm beds, stall, dialogue, villager bodies, saving, the finale (`--ending=go` for the other ending) |
| `--fairplay[=days]` | Honest playthrough bot (no free coins): farm, stall, odd jobs, post, easy favours, funds what it can afford, then the ending. Prints `FAIRPLAY:` lines and a summary. Add `--fairfull` to fund every project before the ending. Use `--savefile=devtest_fair` |
| `--burst=dir` (+ `--every=N`) | Save a screenshot every N frames (default 30) into a folder, e.g. to check a cutscene frame by frame (use `--fixed-fps 30`) |
| `--areamap=x0,z0,x1,z1` | Print an ASCII map: `#` road, `T` tree, `B` building or other solid thing, `.` open ground |
| `--fpslog=secs` | Print the frame rate and worst frame each second with normal vsync (`--vsyncmode=0..3`, `--maxfps=N` to compare) |
| `--soundexport=door_open,rain` | Save those sounds as .wav files in user://sounds and print how loud they are |
| `--grab` | Pick up the nearest liftable thing before the screenshot (see how it's held) |
| `--thirdperson` | Third-person camera for this run only (first person is the saved default) |
| `--bagfill` | Put a few of everything in the bag (with `--bag` for screenshots) |
| `--pause=Hidden` | Open the journal on a page; matches the start of the tab name |
| `--nohud` | Hide all on-screen UI (clean screenshots) |
| `--noshafts` | Hide the forest light shafts (for comparisons) |
| `--voicesample=file.wav` | Save every villager saying a line in their babble voice |
| `--snow` | (With `--day=24`) it's snowing and snow is already lying |
| `--slots` | (Without `--world`) open the title screen on the save slots |
| `--rowing` | Sit in your own rowboat out in the bay |
| `--hold=move_forward` / `--jump` | Hold keys / jump just before a screenshot (`--jumpframes=N` frames before) |
| `--finale` | Jump to the finale on Lookout Hill |
| `--epilogue=stay\|go` (+ `--epilogue_auto=secs`) | Jump straight to the epilogue and The End (auto-pages for screenshots) |
| `--boardtab=N` | Open the Town Board on tab N (4 = Everything) |
| `--selfie` | Camera in front of the player (outfit screenshots) |
| `--day=N` | Start on day N (and its season: 1-7 spring, 8-14 summer, 15-21 autumn, 22-28 winter) |
| `--collectall` | Find every collectible (to see the museum full) |
| `--farmdemo` | (With `--projects=all`) buy every upgrade and fill the beds with ripe crops |
| `--projects=all` | Fund town projects straight away (or a list: `square,farm_repair`) for screenshots |
| `--intro` | Play the arrival cutscene (it plays by itself on a new game) |
| `--reveal=<project>` | Play a project's reveal cutscene (pair with `--projects=<project>`) |
| `--firstride` | Ride Route 0 from Fernhollow with its first-run cutscene (pair with `--flag=bus_runs`) |
| `--moment=<m>` | Play a story moment: `project:<id>`, `chapter:<quest id>`, `dot` or `fair` |
| `--ice` | Freeze Whispering Lake whatever the season |
| `--shadows=0\|1\|2` | Shadow quality for this run only (benchmarking) |
| `--cozy=roast\|berries\|snowman\|swing\|mushrooms\|kite` | Set up one of the little activities for a screenshot (`--bush=N` picks the bramble or mushroom patch; mushrooms need `--day=17`) |
| `--clutter=N` | Strew N loose objects round town and the farm (pair with `--bench`) |
| `--wildcheck` | Tour the map at three times of day and list animals underground, outside the world, far from home or stuck fleeing |
| `--savesafety` | Save twice, damage the save file on purpose, check the backup takes over and saving again repairs it (use with `--savefile=devtest_safety`) |
| `--floatcheck` | List every prop with a gap under it (finds floating things), then quit |
| `--reachtest[=v]` | A bot climbs each giant mushroom with jump velocity v (default the player's) |
| `--shop[=vendor]` / `--kitchen` | Open the shop (Mabel or Nell) or the stove window, for screenshots |
| `--folk[=a,b]` | Villagers in a row facing the camera (hats, hair, beards check) |
| `--frame=<species>` | Camera close-up of the first animal of that kind |
| `--leaps` / `--leapat=x,z` | Fish jump constantly (optionally always at one spot), for screenshots |
| `--noscenes` | Don't play story-moment cutscenes automatically (chapter endings fall back to the HUD title) |
| `--side=3.5` (+ `--sidepos=x,z,yaw`) | Camera beside the player, following (riding/pose checks) |
| `--doorway` | Mabel and Gerald meet in her doorway |
| `--soundcheck` | Print how much each sound is turned down |
| `--quit` | Exit when done |

Every milestone is checked with the self-test, simulated villager days and screenshots before it's called done.

| `--croptest` | Every crop grows and harvests into a real item, recipes use known items, leeks stay quick in winter, bed colours apply, the orchard goes young / ripe / resting / bare and saves. Prints CROPTEST: PASS |
| `--sittalk` | Aim at a seated villager: the prompt must be them. Prints SITTALK: PASS |
| `--roadcheck` | Farm beds and orchard trees clear of roads, trails and wild trees (`--roadgrid` adds a map of the farm). Prints ROADCHECK: PASS |
| `--icons[=sheet.png]` | Checks every pixel icon sprite and optionally saves a contact sheet. Prints ICONS: ... PASS |
| `--cam=x,y,z,lx,ly,lz` | A free camera for screenshots |
| `--depotcheck` | Depot floor height vs the ground under it |
| `--dogtest` | Otis's favour keeps Biscuit lost (same spot) until found. Prints DOGTEST: PASS |
| `--weathertest` | 20 simulated years of weather: dry start, max dry spell, snow on day 22. Prints WEATHERTEST: PASS |
| `--training` | Show the first-minute lessons (add `--trainingtest` to run through them: TRAININGTEST: PASS) |
| `--givetest` | Give an apple from the bag in a conversation (GIVETEST: PASS) |
| `--eyecheck` | First person from the first frames: your own body never in view (EYECHECK: PASS) |
