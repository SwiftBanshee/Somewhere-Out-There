# Development Log

## 2026-12-02 - Milestone 5: Living World

**Built**
- Gossip (`NPCManager`): player deeds (gift, hit, soaked, gnome, smash, fish, bell13, dog, power) become
  news known by witnesses within 18 m (or everyone, for public ones). Chats pass news on and shift
  opinions; villagers bring up what they've heard in dialogue.
- Relationship-aware place choice: friends nearby make a bench more attractive, rivals make it unattractive.
- `TownEvents`: daily planning (days 1-4 show each event in turn, then a cycle plus chance), morning
  announcements and notice board updates, bunting and lanterns built in code, a synthesized festival
  tune, power cut wired into lamps, house lights and window glow, a fuse box lever, the Visitor (an NPC
  that only exists at night after the beacon).
- Biscuit the dog (`Dog`): home / lost / follow states and a reunion with Otis or Hattie.
- Brain: new activities (relax, feed_ducks, fetch_water, festival, search_dog), sleeping in real beds
  (lying pose), event-driven extra options, gossip in chats, held props (rod, bucket, crumb bag), dancing.
- Homes furnished; doors knock-able (residents decide based on friendship); you can always let yourself out.
- Simple local steering around villagers and the player. 6 new secrets (39 total).

**Tested**
- Simulated full days at 20x: Market Day shopping, home relaxing, beds, duck feeding, Juniper stargazing.
- Forced evening with all events: dog searches, Lantern Night gathering, the Visitor at 9 PM.
- Self-test: gossip spreads and is mentioned, knocking (refused / welcomed), dog reunion, power cut +
  fuse box, festival secret, Visitor met, villagers in bed at 23:00. All pass; editor loads cleanly.
- Screenshots: Lantern Night, power cut, Market Day bunting, a villager asleep in bed.

**Bugs found & fixed**
- PowerShell variable-name clash scrambled furniture parent paths (caught on load, fixed).
- New places were placed before their parent node in the scene file (moved).
- Godot treats `null` as "no default" for metadata - reads now check `has_meta` first.

**Known issues**
- Steering is simple; villagers can still bump in narrow doorways.
- Villagers already doing something when an event starts finish that first (e.g. Gerald fishes into Lantern Night).

## 2026-12-02 - Milestone 3: Interaction Systems

(Order note: Milestone 4 was built before this one was finished. From now on, milestones are done strictly in order.)

**Built**
- Interactor rewrite: turn (R) / tip (G) while holding, precise placement with Right Mouse (the object
  glides to the aimed surface, upright, and is set down exactly), F to use the held item, and dragging
  for objects too heavy to lift (`Carryable.draggable`).
- `Openable`: lids, drawers, cupboard doors. Stored items are frozen children of the container and are
  released into the world when picked up.
- `Switch` + `switch_config`: levers/valves calling `on_switch(on)` on their targets. Door and Fountain support it.
- Fishing rod (cast into deep water, wait, a short bite window, catch a fish or a boot); fish dropped back
  into the water swim away.
- Cooking at the campfire (apple -> baked apple, fish -> cooked fish); bucket pouring (F) with effects on
  fires, flower boxes and villagers; default gift reactions for food.
- `Breakable` component + clay pots (one drops a note); synthesized smash sound.
- Rabbits and ducks flee from impacts. Heavy piano and big crate. Grippier crates.
- World: R.'s chest in the cabin (fishing rod + licence), dresser in the corner house (deed + old apple),
  cupboard + piano in the farmhouse, pots in town and on the farm porch, the barn lever and what's in the
  barn, the fountain valve. 6 new secrets (33 total).

**Tested**
- Self-test covers: precise placing (exact position, upright), chest + rod release, a fishing catch,
  cooking, gifting a baked apple, filling and pouring a bucket on a villager, a pot breaking from a fall,
  lever -> barn door, valve -> fountain, dragging the piano, rabbits fleeing. All pass, no errors.
- Villager-day regression and the editor load check are still clean. Screenshots of the barn, chest,
  dresser and fountain.

**Bugs found & fixed**
- A fish caught from the dock spawned over the water and instantly swam away -> catches now land at your feet.
- The cupboard door swung into the cupboard -> hinge direction fixed.
- Lever/valve targets couldn't be set per copy -> a root config script passes them to the inner Switch.

**Known issues**
- The bus is far bigger than the barn door. (Deliberate. Probably.)
- Precise placing only works on fairly flat surfaces (not walls).
- Items taken out of containers become normal objects; you can't "store" things back in yet.

## 2026-12-02 - Milestone 4: Villagers

**Built**
- `NPCProfile` resources for six villagers: Mabel (shopkeeper), Gerald (fisherman, gnome owner),
  Otis (postman, rings the noon bell) and Hattie (gardener/stall, married to Otis), Juniper
  (stargazer, believes in the lights) and Toby (camper, wrote the campsite logbook).
- `NPC` body built from the profile (hair styles, hats, beards, colours, height), walking with
  physics near the player and a cheap kinematic mode far away, doors, sitting, hiding indoors.
- `NPCBrain`: plain-text schedules, utility scoring (personality x needs x randomness), activity
  runner, chats with other villagers, catch-up after time skips.
- `NPCManager`: auto-linked waypoint graph (A*), POIs + automatic bench places, route planning
  through building doors, relationships, chat lines (friendly / rival / couple / night).
- Dialogue window, conversation camera, gifts, memory, reactions to thrown objects, Journal "People".
- Refactor: player animation moved into a shared `CharacterVisual` used by villagers too.

**Tested**
- Simulated whole days at 20x speed with an hourly report of every villager - schedules, homes,
  work, stargazing, tent sleeping and chats all behave.
- Self-test: gnome to Gerald, apple to Hattie, full conversation through the real UI, hitting a
  villager (memory + friendship drop). All pass, no errors. Editor loads cleanly.

**Bugs found & fixed**
- Chat lines were timed in real seconds, so with fast time villagers chatted for hours and looped.
  Now paced in game time with a 90-minute cooldown, and chats end when the schedule moves on.
- A villager held for a chat stayed frozen for 40 real seconds (16 game hours at test speed).
  Holds are now in game time and released when the chat ends.
- Random scoring inside a sort caused an engine warning - now scored once, then sorted.
- Villagers walked across the map for a bench - places are now strongly weighted by distance.
- Dialogue box cut off its last option; player blocked the view of the villager (camera fix).

**Known issues**
- Villagers don't avoid each other or the player while walking (they politely clip through each other
  when far away, and use a "hop past it" fallback if stuck near you).
- Relationships, memories and the player's friendships reset when you return to the title (no saving yet).
- Villagers inside houses are hidden rather than shown doing indoor things.
- Mabel's shop doesn't sell anything yet (needs inventory and money - Milestone 8).
## 2026-12-02 - Milestone 2: World Polish

**Built**
- Item-on-object system: `Carryable.item_id` + `Interactable.accepts_item / use_item` + a generic
  `ItemReceiver` component. The interactor now scans for receivers while you carry something.
- Doors: keys (`key_id`) and opening hours; `Building` exposes both plus `unlock_secret`.
- General Store interior (open 8-18, lights on while open) and the corner house interior.
- New props: key, apple, shelf, shop counter + register, market stall, picnic table, flower box,
  notice board, strange fragment.
- Terrain footpaths (`trails`) - narrow, faint, no flattening; trees avoid them, bushes don't.
- `Cave` generator (rock ring, tunnel, two-sided dome, crystals, light, sphere collisions).
- Mystery: journal page, Strange Fragment, stone beacon that summons the sky light.
- Footstep sounds chosen by surface.

**Tested**
- Self-test extended: key unlocks door, bucket fills at well, water puts out campfire, firewood
  relights it, fragment placed in the stones at 1 AM, footsteps on grass/road/wood. All pass.
- Screenshots: store, corner house, market, cave exterior/interior, beacon at night.
- Editor loads world.tscn (with the new @tool cave) without errors.

**Bugs found & fixed**
- New class not visible until Godot's class cache refreshed (needs an import / opening the editor).
- Delayed cleanup timer referenced a destroyed item (burned firewood) -> now stores the object id.
- Store interior too dark/blue by day -> shop lights stay on during opening hours.
- Two scene-generation slip-ups (PowerShell variable names are case-insensitive) caught before saving.

**Known issues**
- Cave walls have small gaps between boulders (light peeks through - looks fine, but you can see out).
- The key can be lost (e.g. thrown down the well). There's no respawn yet - saving/persistence will handle this.
- The beacon stays forever once lit; what it summons comes in a later milestone.

## 2026-12-02 - Milestone 1: Playable Foundation

**Environment**
- Godot 4.7.2 stable (official), Windows 10, Forward+ renderer on Direct3D 12, Jolt physics.
- Godot was running from a temporary zip folder; copied to `C:\Users\quyon\Godot\` so it won't disappear.
- Project started empty (fresh `game-1` project).

**Decisions**
- *Art:* everything is built from code-generated low-poly shapes with a shared colour palette.
  Zero external assets means no broken references, no licence questions, and a consistent look.
  Free CC0 packs can be layered in later (docs/ASSETS.md).
- *Sound:* no audio files available, so `SoundBank` synthesises effects (chime, bell, splash,
  boing, quack, crickets, wind...) at startup.
- *World:* hybrid - landmarks, roads, lakes, hills and buildings are designed by hand (data in
  the Terrain inspector + placements in world.tscn); trees/grass/rocks/flowers are scattered
  procedurally using MultiMesh chunks for performance.
- *Interactions:* component-based. Any physics body becomes interactive by adding a child node
  with an Interactable-derived script. No giant "god script".
- *Input:* registered in code (`Settings`) - keyboard + gamepad from day one.
- *Physics interpolation:* left off; the camera follows in the physics step to avoid jitter.

**Built**
- See ROADMAP.md, Milestone 1 - all items complete.

**Tested**
- Headless self-test (`--selftest`): loads world, finds 67 interactables, picks up and throws a
  crate (9.5 m), opens a door, sits/stands, reads notes - no script errors.
- Rendered screenshots at morning/noon/evening/night across town, cabin interior, lake, farm,
  hill - lighting, glowing windows, lamps, stars and fireflies all verified.
- Opened world.tscn in the editor (headless) - editor-side terrain/building tools load cleanly.

**Bugs found & fixed during the milestone**
- Door script type inference error; scene-file node references for the day/night cycle;
  a corrupted script path in the mushroom scene; chimney poking through the ceiling;
  full-screen UI elements (menu backdrop, sleep fade, pause dimmer) sized to zero;
  sky lighting too blue in the evening; stone glow too strong.

**Known issues / limitations**
- No saving yet - secrets & time reset when you return to the title screen.
- Placeholder character; procedural animation only.
- Objects placed in the editor inside `GroundSnap` containers show at their editor height until
  the game runs (then they drop to the ground).
- Rabbits/ducks are simple ambient critters, not the full animal system.
- Town buildings (except the cabin and farmhouse) are locked - interiors come later.
- Very steep slopes near the border mountains can be climbed in places until the invisible wall.
