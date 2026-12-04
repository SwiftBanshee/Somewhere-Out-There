# Somewhere Out There

*A little countryside, a lot of maybe.*

**Somewhere Out There** is a cozy, open-world 3D countryside sandbox made with **Godot 4.7**.
You step off a bus that never comes back and find yourself near Fernhollow, a sleepy little
town surrounded by forests, a lake, an abandoned farm and a hill where strange lights appear at night.

There's no quest line telling you what to do. Explore, meet the villagers, pick things up
and throw them, find hidden places, and, if you want to, piece together what's really going on
up on Lookout Hill.

> **Status:** early prototype (v0.6). Playable, growing one milestone at a time.
> Every milestone leaves the game in a working state.

![Arriving at the bus stop](docs/screenshots/spawn.png)

| | |
|---|---|
| ![Fernhollow at night](docs/screenshots/night.png) | ![Whispering Lake at sunset](docs/screenshots/lake.png) |
| ![Lantern Night in the square](docs/screenshots/m5_festival.png) | ![Talking to Hattie](docs/screenshots/m4_npc_talk.png) |
| ![Market Day](docs/screenshots/m5_market.png) | ![Fast asleep](docs/screenshots/m5_bed.png) |
| ![The hidden cave](docs/screenshots/m2_cave_in.png) | ![Something in the barn](docs/screenshots/m3_barn.png) |

---

## Table of contents

1. [What you can do right now](#what-you-can-do-right-now)
2. [Getting started](#getting-started)
3. [Controls](#controls)
4. [Roadmap: milestones in order](#roadmap-milestones-in-order)
5. [How the project is built](#how-the-project-is-built)
6. [Project structure](#project-structure)
7. [Art, audio and assets](#art-audio-and-assets)
8. [Developer tools and testing](#developer-tools-and-testing)
9. [Known issues](#known-issues)
10. [Credits and licence](#credits-and-licence)

---

## What you can do right now

**Explore a handcrafted valley**
- The town of **Fernhollow**: a general store, a house for sale, a post office, homes, a fountain,
  a well, the town bell, a market stall, a notice board and lamp-lit streets.
- **Whispering Lake** with a dock, ducks and lakeside benches.
- The **Old Pine Cabin** in the forest (someone left in a hurry), the abandoned **Hollow Farm**,
  **Ember Campsite**, the **Mushroom Grove**, and **Lookout Hill** with its ring of standing stones.
- Hidden places for people who look carefully.
- Mountains all around, with procedurally scattered forests, meadows, grass, flowers and rocks.

**Live through day and night**
- A full day/night cycle (a day lasts 20 real minutes), with sunrises, sunsets, stars, a moon and drifting clouds.
- Street lamps and windows light up at night, fireflies come out, crickets and owls replace birdsong.
- Sleep in a bed to skip the night, or hold **T** to fast-forward.

**Play with the world**
- Pick up, carry, drop and **throw** objects (hold to charge), or push things by walking into them.
- **Turn and tip** what you're holding, and **place it precisely** exactly where you aim.
- **Drag heavy furniture** too big to lift, like an old piano or a big crate.
- **Open containers:** a chest, dresser drawers and cupboards, with things tucked away inside.
- **Pull levers and turn valves** that control other things: a jammed barn door, the fountain.
- **Go fishing** with a rod (fish, or the occasional soggy boot), **cook** apples and fish over the campfire,
  and **pour out buckets** of water (on fires, flowers... or villagers).
- **Break things:** clay pots smash into pieces, and some have something hidden inside.
- Things float in water, bounce, knock each other over and make sounds when they hit.
- Open doors, sit on benches and armchairs, read notes and letters, switch lamps on and off,
  tune an old radio, ring the town bell, jump on giant bouncy mushrooms, swim in the lake.
- **Use items on things:** unlock doors with keys, fill a bucket at the well, put out a
  campfire with water, feed a campfire firewood, roast food, give gifts.
- Shops have opening hours.

**Meet the villagers**
- Six residents, each with a personality, a home, a job and a daily routine:
  a shopkeeper, a grumpy fisherman, a cheerful postman, his gardener wife, a stargazer and a very lazy camper.
- They walk around town, go to work, sit on benches, fish, garden, deliver post, ring the
  noon bell, stargaze, chat with each other in speech bubbles, and go home to sleep.
- They have friendships, rivalries and a marriage, and these change over time. Friends sit near each other; rivals keep their distance.
- Talk to them, give them gifts, and they'll remember you. They'll also remember if you throw something at them.
- **They gossip.** If someone sees you do something nice (or not so nice), the whole town hears about it soon enough.
- **They live at home:** relaxing in armchairs in the evening and sleeping in their own beds. Knock on a friend's door and they'll let you in.
- They feed the ducks, fetch water for the flowers, read the notice board, and walk around you instead of through you.

**Town events**
- Something different happens most days: **Market Day**, a **lost dog** who needs finding, a **power cut** you can fix,
  **Lantern Night** with lanterns, music and dancing in the square... and, later on, a **mysterious Visitor**.

**Wildlife**
- Deer, foxes, songbirds, cats, a stray dog, frogs, an owl, rabbits and ducks, each with their own habits and hours.
- Walk, don't run. Offer food, or leave it on the ground and step back. Earn their trust and they'll follow you around.
- Some strays are looking for a home. Keep a **field guide** of everything you've spotted.

**Weather and music**
- Clear days, grey skies, rain showers and soft morning fog. The world reacts: villagers hurry indoors, birds shelter, frogs come out, the ground gets wet.
- Gentle music that composes itself as you play, changing with the time of day, the weather and where you are.
- Settings for music and effects volume, text size, tap-to-run, and rebinding every key.

**Beyond the hills**
- Follow the road past the farm, over the Eastern Pass, to **Brindle Cove**: a fishing village with a jetty, boats, a fish shop and a lighthouse that turns the wrong way.
- Sea fishing with a fish log of 13 species, skipping stones, sleeping out under the stars, a bicycle, and a bus that (eventually) runs between the two valleys.

**A life here**
- Earn coins by selling fish, cooking and finds to Mabel; spend them on food, furniture, hats, jackets... and a house.
- Make R.'s cabin yours, buy the corner house, and arrange furniture however you like.
- Get better at fishing, cooking, foraging and befriending animals as you do them.
- **Your progress is saved.** Continue from the title screen; the game also saves when you sleep, go back to the title or quit.

**Discover things**
- Named places to discover and **69 hidden secrets and easter eggs**, tracked in the Journal (Esc)
  with vague hints for the ones you haven't found.
- **Collections:** rare pressed flowers, old postcards from people who passed through, and strange blue stones.
- **Small finds** that are different every time you start a new game. Wander off the paths.
- A light, optional mystery told through notes, rumours, a radio, a cave and the night sky.
  You can ignore it forever and just enjoy the countryside.

---

## Getting started

### Requirements
- [Godot Engine **4.7**](https://godotengine.org/download) (standard version, not .NET).
  Nothing else: no plugins. The only outside files are two CC0 character models, already included (see `assets/CREDITS.md`).

### Run the game
1. Clone or download this repository.
2. Open Godot, click **Import**, and select the `project.godot` file in this folder.
3. Press **F5** (or the ▶ button in the top right).

> The first time you open the project, Godot needs a moment to import everything.
> If you ever see "could not find type" errors after pulling new code, close and reopen the project.

### Edit the world
Open `scenes/world/world.tscn` in the editor. Houses, the terrain and caves are built by tool
scripts and update live when you change their settings in the **Inspector**.

---

## Controls

| Action | Keyboard / Mouse | Gamepad |
|---|---|---|
| Move | W A S D | Left stick |
| Look around | Mouse | Right stick |
| Jump / swim up | Space | A |
| Run | Shift (hold) | L3 |
| Interact: use, open, sit, read, pick up, drop, talk | E | X |
| Use the item you're carrying on something | E (while aiming at it) | X |
| Throw what you're carrying | Hold Left Mouse, release | RB |
| Place what you're carrying precisely | Hold Right Mouse, aim, release | LB |
| Turn / tip over what you're carrying | R / G | D-pad right / up |
| Use what you're carrying (cast a rod, pour a bucket) | F | Y |
| Drag something too heavy to lift | E (again to let go) | X |
| Put what you're carrying in your bag | Q | B |
| Open your bag (items, furniture, outfit, skills) | I or Tab | D-pad down |
| Placing furniture: put down / turn / cancel | Left Mouse / R / Right Mouse | – |
| Pack up furniture you placed | X (aiming at it, in your home) | D-pad left |
| Get on / off your bicycle | E (aiming at it / at nothing) | X |
| Skip a stone | Hold Left Mouse and throw a flat stone low and level over deep water | RB |
| Sleep in a bedroll (at night) | F while holding it | Y |
| Pick a reply in a conversation | 1 – 5 (or click) | – |
| Zoom camera | Scroll wheel | – |
| Fast-forward time | Hold T | Back |
| Pause menu and Journal | Esc | Start |
| Fullscreen / FPS counter | F11 / F3 | – |

Tip: wildlife runs if you sprint at it. Walk calmly. To feed an animal, carry food it likes, aim at it and press E.

---

## Roadmap: milestones in order

We build the game in milestones, **in order**. Each one ends with the game working and playable.

✅ done · 🔶 partly done · ⬜ not started yet

### ✅ Milestone 1 – Playable Foundation
*Get a character walking around a real world.*
- [x] Project structure, global managers, keyboard and gamepad controls
- [x] Title screen with settings; pause menu with Journal, Settings and Controls
- [x] Third-person character: walk, run, jump (with forgiving jump timing), swim, sit
- [x] Camera that orbits, zooms and doesn't clip through walls
- [x] Animated character made in code (walk cycle, squash and stretch, blinking)
- [x] Day/night cycle with sun, moon, stars, clouds and changing sky colours
- [x] Handcrafted terrain: roads, hills, a lake and mountains around the edge
- [x] Procedural nature: trees, rocks, bushes, grass, flowers and mushrooms
- [x] Fernhollow, the bus stop, cabin, farm, lake and dock, campsite, Lookout Hill, mushroom grove
- [x] Interaction system: pick up, carry, drop, throw, push, doors, seats, notes, lamps, bed, radio, bell
- [x] Floating objects, impact sounds, generated sound effects and ambience
- [x] Ambient rabbits and ducks
- [x] Discoverable places, 18 secrets, and the first seeds of the mystery

### ✅ Milestone 2 – World Polish
*Make the world richer and more interactive.*
- [x] Use carried items on things (keys on doors, buckets on the well, water or firewood on fires)
- [x] Doors with keys and opening hours
- [x] Inside the General Store (open 8:00–18:00) and the corner house for sale
- [x] Market stall, picnic tables, flower boxes and a notice board
- [x] Faint footpaths, and a hidden trail to a walk-in crystal cave
- [x] Next mystery step: the Strange Fragment and the stone beacon
- [x] Footstep sounds that change on grass, gravel, wood and water
- [x] 5 more secrets (23 total)

### ✅ Milestone 3 – Interaction Systems
*Make physical play deeper and more satisfying.*
- [x] Pick up, carry, throw, push, doors, seats *(from Milestone 1)*
- [x] Using items on objects, keys, the first combinations *(from Milestone 2)*
- [x] Turn and tip held objects, and place them precisely where you aim
- [x] Containers: a chest, dresser drawers and a cupboard that open and hold things
- [x] Switches, levers and valves that control other things (the barn door, the fountain pump)
- [x] Fishing (with a rod from the cabin), cooking at the campfire, filling and pouring buckets
- [x] Gifts villagers love (baked apples, cooked fish... and a few special ones)
- [x] Dragging heavy furniture; grippier crates for steadier stacking
- [x] Animals bolt from crashes and thrown objects (villagers already react)
- [x] Breakable clay pots (one has a surprise inside)
- [x] 6 more secrets (33 total)

### ✅ Milestone 4 – Villagers
*Give the town people who live their own lives.*
- [x] Six villagers with homes, jobs, looks and personalities, set up in easy-to-edit data files
- [x] Walking routes along the roads, and going in and out of buildings through doors
- [x] Daily schedules, plus choices driven by personality and needs
- [x] Activities: sleep, work, wander, sit, chat, shop, fish, garden, stargaze, deliver post, ring the noon bell
- [x] Villagers chatting with each other: friends, rivals and a married couple
- [x] Conversations with you: mood, life story, tips and rumours
- [x] Memory of you, friendship levels, gifts, and reactions to being hit
- [x] Cheap simulation for distant villagers, so the town can grow
- [x] "People" page in the Journal; 4 more secrets (27 total)

*(Built before Milestone 3 was finished. Now that 3 is done, we carry on in order.)*

### ✅ Milestone 5 – Living World
*Make Fernhollow feel alive even when you're not looking.*
- [x] Personalities, relationships, basic memories, villager-to-villager chats *(from Milestone 4)*
- [x] Gossip: villagers who see what you do tell others, it changes how the town feels about you, and they bring it up when you talk
- [x] Relationships change behaviour: friends sit near each other, rivals keep their distance
- [x] Town events: Market Day, a lost dog (Biscuit!), a power cut, Lantern Night, a mysterious visitor
- [x] Villagers use more of the world: feeding ducks, fetching water for the flowers, reading the notice board
- [x] Visible home life: relaxing in armchairs, sleeping in their own beds; knock and friends let you in
- [x] Villagers steer around each other and around you
- [x] 6 more secrets (39 total)

### ✅ Milestone 6 – Wildlife
*Animals that are part of the world.*
- [x] Ambient rabbits and ducks *(from Milestone 1)*
- [x] A reusable animal behaviour system (wander, graze, flee, eat, follow, sleep, fly, perch), driven by one data table
- [x] More species: deer (with fawns), foxes, songbirds, cats, a stray dog, frogs and an owl
- [x] Different behaviour by time of day: foxes and frogs come out at night, the owl only at night, birds by day, sleepy cats and deer
- [x] Feeding (from your hand, or leave food on the ground and step back), trust and befriending; adopt a stray who follows you and waits where you tell them
- [x] Animals react to villagers and to each other (rabbits and birds scatter from foxes, cats and dogs)
- [x] New food: carrots (farm patch, regrows) and bread (market stall and lake bench, fresh each morning)
- [x] Field guide page in the Journal; 8 more secrets (47 total)
- Later: squirrels, fish you can see in the lake, animals drinking

### ✅ Milestone 7 – Exploration
*More to find, more reasons to wander.*
- [x] Discoverable places, secrets, notes and a hidden cave *(from Milestones 1–2)*
- [x] The first chapters of the Lookout Hill mystery *(from Milestones 1–2)*
- [x] Collectibles (6 pressed flowers, 6 old postcards, 5 strange stones) with a Collection page in the pause menu
- [x] Small discoveries that change every playthrough (a lost backpack, an old campsite, a picnic, a cairn, a shrine...)
- [x] More hidden paths and secret spots: a fairy ring, a stargazer's lookout, a scorched clearing
- [x] More environmental storytelling at the abandoned farm and the cabin
- [x] The next chapter of the mystery: what answered the beacon?
- [x] 7 more secrets (54 total)

### ✅ Milestone 8 – Progression & Properties
*Make your progress last and give you a place to call home.*
- [x] Saving and loading: the clock, secrets, collections, friendships, gossip, pets, the mystery, unlocked doors and where every object is. Continue from the title screen; autosaves when you sleep, go back to the title or quit
- [x] A bag (Q to put things in, I to open it) and coins
- [x] Buying and selling at Mabel's store: food, furniture, clothes, even a house
- [x] Claiming R.'s cabin and buying the corner house
- [x] Furniture placement and decorating in homes you own (and packing it up again)
- [x] Skills that grow with use (fishing, cooking, foraging, animals), each with a small perk
- [x] Hats and jacket colours (some hats are rewards)
- [x] 4 more secrets (58 total)
- Later: Hattie's stall, more save slots

### ✅ Milestone 9 – Expansion
*Make the world bigger.*
- [x] A new region over the mountains: the Eastern Pass and **Brindle Cove**, a seaside village on a round bay, with a lighthouse and a jetty
- [x] Region streaming: far-off places "sleep" (not drawn, paused) and wake as you approach, so the world can keep growing
- [x] Three new villagers: Captain Ada the harbour master, Nell the fishmonger and Wendell the lighthouse keeper
- [x] Another property to own: Seaview Cottage
- [x] Proper fishing: 13 species across the lake and the sea, sizes, a fish log, night-only rarities, and Nell, who pays more for fish
- [x] Camping (a bedroll to sleep anywhere) and a mini-game: skipping stones
- [x] Getting about: a bicycle, and the elusive Route 0 bus (it does come back!)
- [x] 9 more secrets (67 total)
- Later: more regions, more cooking recipes, a boat

### ✅ Milestone 10 – Polish
*Make it feel great.*
- [x] A properly animated player character (Quaternius, CC0): two bodies to choose from in the bag's Outfit tab, with idle, walk, run, carrying, jumping, sitting and riding; hats, jacket colours and the backpack all fit. The original code-built body is still available as "Classic"
- [x] Music: gentle tunes composed on the fly, with moods for day, evening, night, rain, the cove and the title screen
- [x] Sound: rain, sea waves, stronger wind in bad weather; separate volumes for music and effects
- [x] Accessibility: key rebinding, text and menu size, tap-to-run, volume controls (no information relies on colour alone)
- [x] Animation touches: characters glance at what you aim at (and villagers at you), gentle breathing when standing still
- [x] Performance check: 270-400 fps across the map on the development PC; far-away regions sleep
- [x] Weather: clear, cloudy, rain and fog, changing twice a day. Villagers head indoors in the rain, birds shelter, frogs come out, fish bite more
- [x] 2 more secrets (69 total)
- Later: seasons

---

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

- **Style:** stylised low-poly, flat-shaded, built from simple coloured shapes generated in code
  (`scripts/world/mesh_kit.gd`). Change one colour in `assets/materials/` and every object using it updates.
- **Sound:** every sound effect and ambient loop is generated from code (`SoundBank`).
- **No third-party assets are used yet**, so there's nothing to license. When we add some, they'll be
  CC0 / public domain (for example from Kenney or Quaternius) and listed in `assets/CREDITS.md`.
  See `docs/ASSETS.md`.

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
| `--quit` | Exit when done |

Every milestone is checked with the self-test, simulated villager days and screenshots before it's called done.

---

## Known issues

- One save slot. Villagers go back to their normal routine when you load (they don't remember exactly where they were standing).
- The new character bodies have no swimming or cycling animations of their own (they're posed from the walk and sit animations). Villagers still use the code-built bodies.
- Villagers' steering is simple: in tight doorways they can still bump into each other.
- Some one-off items can be lost for good (for example, thrown down the well). Food regrows and Mabel restocks.
- Small gaps between the cave's boulders let daylight peek through.

---

## Credits and licence

- Made with [Godot Engine](https://godotengine.org) (MIT licence).
- All art, sound and code in this repository were made for this project. No third-party assets yet.
- **Licence:** not chosen yet. Until one is added, all rights are reserved by the project owner.
  (If you want others to be able to reuse the code, MIT is a common choice. Add a `LICENSE` file.)
