# Development Log

## 2026-12-09 - Lost dog, weather, a year-long story

- Lost Dog: Biscuit always went home the next morning, and Lost Dog days were random, so Otis's favour could stall.
  While the favour is open he's lost every day, in the same spot, until found (`--dogtest`).
- Weather: at most 5 dry days in a row after the dry start; winter opens with snow (`--weathertest`, 20 years).
- (A winter wait for the finale was tried and taken out again: speedruns should be possible.)
- Shore fishing: the catch goes straight into the bag (Progress.collect; a full bag drops it at your feet).
- Cutscenes show your body even in first person (the camera rig shows it whenever another camera is live).
- Conversations: "Give from bag" (only if they'd take something in it) lists those items with pixel icons;
  NPC.accepts_item(id, name), receive_gift(item, in_talk) returns the reply; refused items go back in the bag (`--givetest`).
- Intro: the opening bus shot no longer starts down in the dark gorge (looked like a cave); it follows the bus
  from behind and above, looking into the open valley. The bus starts where the valley opens (z 134, was 152).
- Start of play: black until the world is built (the first frames showed the inside of your own head in first
  person), then the body is re-hidden and the view fades in (`--eyecheck`). The training's third-person start no
  longer overwrites your saved view setting.
- New games start in third person and teach walk / jump / V in three lessons (Training, `--training --trainingtest`).

## 2026-12-09 - Playtest fixes (movement, farm, icons, stove, cove)

- Smoother movement: physics interpolation on; the camera follows the interpolated player every frame (was 60 Hz).
  Teleports reset interpolation (player, villagers). Daytime fill light brighter and less blue; softer SSAO.
- Cat meow lower and quieter. Clover takes a treat even once you may ride her. Seated villagers can be talked to
  (aiming at them or their bench). E/F hints moved from mid-screen to above the bottom edge.
- Farm beds were on the farm road: moved to a cleared, flattened field south of the road; orchard north of it.
- Route 0 depot sat on a slope (ground through the floor, bed sunk): flat pad. `--floatcheck` now also reports sunk
  props and buildings with ground through the floor (none left).
- Hand-made 16x16 pixel icons for every item (PixelIcons), no emojis in the bag. Stove: recipe cards with dish and
  ingredient pictures, have/need counts, cookable first.
- Chapter 3 now goes through Wendell at the Brindle Cove lighthouse.

## 2026-12-09 - Quieter footsteps

- Footsteps were too loud: new muffled step sounds, about 11 dB quieter, on their own Footsteps bus (Settings slider,
  default 60%, still under Sound effects). Snow crunch when the ground is snowy.
- Villagers relaxing at home when you save sit back down at home on load instead of picking something new.

## 2026-12-08 - Garden visits, mastery jackets

- Villagers at 2+ hearts may walk out to sit at one of your outdoor seats (10 AM-6 PM, dry days, one a day); the first
  visit gets one note. Hollow Farm joined the villagers' path graph so they can get there.
- New town lines about your garden and visitors (dialogue conditions `visited_garden`, `garden:n`, `furnished:n`).
- Finishing a list on the Board's Everything tab (field guide, fish, friends, every crop) gives a mastery jacket; all
  lists gives *Fernhollow, completed*. Harvests now record which crops you've grown.

## 2026-12-08 - Produce in town life, gardens

- Odd jobs for the new crops and fruit (7 new, some seasonal: new `season:summer|autumn` requirement in `Story.meets`).
  Rowan's daily bakery order now asks for whatever's in season (best-season crops, ripe orchard fruit).
- **Gardens:** `Progress.FURNITURE` `outdoor` pieces (bench, flower box, barrel + new picnic table, garden lamp, fence
  panel, scarecrow, garden tent) can be placed anywhere in a home's `garden` (`Homes.HOMES`: farm 24 m, cabin 9 m,
  Seaview 6 m); indoor furniture still needs the 3 m yard. Shop lists GARDEN separately. `--gardentest` PASS,
  `--garden` for screenshots.

## 2026-12-08 - Conversations survive saving, the orchard

- **Saving mid-chat:** the talker saves `socialize` (with whom, rounds, time left) and the listener saves `held`. On load,
  `NPCBrain._resume_chat` puts both back only if both halves were saved, in either order. `--chatsave` PASS.
- **Orchard** (upgrade `orchard`, 90 coins, needs the farm fields): four fruit trees east of the beds (`story.json`
  `orchard_trees`): three days to settle, fruit every other day in season, bare in winter. `Story.orchard` saved.
  New items cherries / pear / plum, recipe Orchard Jam, quest-card hint when trees are ripe. Tested in `--croptest`.

## 2026-12-08 - Walls, town talk, new crops

- **Conversation camera:** picks the shoulder with room (rays both sides); walled in on both, it switches to a face-to-face
  eye view for that conversation (`CameraRig._talk_close`). Checked with `--talk=mabel --talkwall --thirdperson`.
- **Town talk:** the fair win already sent a `fair` deed but `NPCManager.DEEDS` had no entry, so nobody mentioned it (fixed).
  New deeds: legendary fish, the white stag, maxing a skill, becoming Good friends with someone. Each has its own reply.
- **Crops:** strawberries (summer), potatoes, leeks (winter, hardy: no winter slowdown) in `story.json` with a `look`
  (tops/round, colours, size) so beds draw any crop. Seeds at Mabel's. Recipes: strawberry tart, leek & potato soup.
  `--croptest` PASS; `--farmdemo` now plants every crop.

## 2026-12-08 - Friendships that mean something

- **Bonds** (`scripts/npc/bonds.gd`, `data/story/bonds.json`): reaching *Friend* / *Good friend* with a villager queues a
  personal moment at your next hello, with a keepsake (a furniture piece, then their own jacket; 13 new reward jackets
  in `Progress.JACKETS`, never sold). Achievement card each time.
- **Birthdays:** every villager has one (season + day). The journal lists them once they like you; 8 AM note on the
  day; the first present that day counts double and gets a birthday thank-you.
- **Gift limit:** first present each day counts fully, the second half, then villagers politely refuse (item kept).
  Stops apple-spamming to Good friend in a minute.
- Journal *People*: hearts + birthdays. Settings: Display/Shadows moved to the top.
- Secrets 88 (*Many Happy Returns*, *Kindred Spirits*). Dev flags `--bondtest` (PASS), `--friends`.

## 2026-12-04 - Pedalling, talking hands, conversation camera

- **Pedalling:** `PoseTweaks.pedal` - each foot follows its crank in a circle (two-bone IK from the hip,
  knee bending forward), feet opposite, crank speed follows riding speed; hands down on the handlebars.
- **Talking hands:** villagers gesture while they speak (speech bubbles, chats with each other, and in the
  conversation window): one hand, then the other, sometimes both, rising and settling with the words.
- **Conversation camera** used to put your head right over the person you were talking to; now it swings
  wider over your shoulder so they stand clear in the middle of the screen, above the conversation box.

## 2026-12-04 - Jump and swim animations, polish

- **Jump:** read the pack's Jump clip from the glTF: it lifts the whole `Body` bone ~0.65 m by itself (after a
  crouch), on top of the physics jump - hence the delayed squat, double-height hop and mid-air landing. Now:
  start at the take-off frame, hold the airborne pose until you land, a short landing squash (skipped when
  running), and `PoseTweaks.jump_lock` keeps the body at its real height. Landing plays the surface's footstep
  (and a thud after a big drop).
- **Swim:** the pack has none, so `PoseTweaks` aims arm and leg bones directly (bone-to-child direction, so
  it works whatever the bones' axes): a breaststroke when moving (glide, sweep, tuck, frog kick; body lying
  flat at the surface, soft splash per stroke) and treading water when still (sculling arms, cycling legs).
- The controls reminder now gets out of the way of conversations and notes. First three minutes re-audited:
  only the opening title.

## 2026-12-04 - The bay: Silas, the rowboat and Gull Rock

- **Silas Penhallow** (`silas.tres` / `silas.json`, slow breathy hum voice) comes home when the town reaches
  *Thriving* and reopens the boatshed on Brindle Cove's beach (new terrain pad). Sells the rowboat (90 coins).
- **Rowboat** (`Rowboat`): a Seat on a moving AnimatableBody; while seated the player rows (W/S), turns (A/D),
  steps ashore with Space (finds dry footing within 5 m). Bobs, oars stroke, won't run aground on terrain *or*
  solid colliders (islands, jetty). Mooring saved in `Story.boat`.
- **Gull Rock** (`TheBay`): an island with Agnes Strand's 1958 workshop and notebook - the lighthouse's true
  story. Secret *Where the Kind People Live*; Wendell's favour *Where the Gulls Can't Get At It*.
- Found on the way: the first island spot was where the bay rises into the border mountains (the valley ends at
  x=390); the island was moved into open water and a decorative boat moved out of its way. Voices are now built
  at load (a first-word synthesis caused a 56 ms hitch). The bay is a streamed region.

## 2026-12-04 - Save slots and Ashby's Bakery

- **Three save slots.** Title screen: Play -> three rows (summary: season, day, town spirit, coins), a
  "Start over" per filled slot that asks twice. Slot 1 keeps the old `savegame.json`, so existing saves carry on.
- **Rowan Ashby** (new resident, `rowan.tres` + `rowan.json`, buzzy bright voice) moves into a new building east
  of the square ("TO LET" until then) the moment the town reaches *Waking* (also re-opened on load). Lives and works
  there (bakes from 5 AM, out and about in the afternoon).
- **Daily bakery order** (`Story.bakery_order()`): two of carrots/apples/pumpkins (pumpkins once you have farm beds),
  paid at 2x shop price + 2 each, 10 coin bonus and town spirit for a full order; hand them to Rowan. Tip line
  points at it when your bag has what he wants. Saved.
- Tested: storytest (bakery, order, slots), selftest, save round-trip, a simulated day with Rowan and Teddy, bench.

## 2026-12-04 - Finishing pass: voices, tips, snow, finale

- **Voices** still sounded alike (same instrument, different settings). Each villager now has a voice *type*:
  hum, buzz, reed, growl, croak, whistle, chirp or warble (different harmonics, envelopes, flutter/pulses,
  per-syllable swoops), plus `voice_glide`. Preview re-rendered (no clipping).
- **Tips:** `Story.suggestion()` picks one concrete next thing (money waiting, crops ready, food to stock,
  fair day, post round, an affordable project/upgrade, someone with a favour, odd jobs). Shown under the
  objective; hidden in conversations.
- **Conversation box** now shrinks to fit its text and buttons.
- **Snow:** rain falls as snow in winter (`Weather.is_snowing()`), snow settles (`Weather.snow_cover`, melts
  slowly) and covers paths as well as grass. Found on the way: wet ground after rain had silently stopped
  working when the terrain moved to its own shader in M16 - it's a shader parameter now.
- **Finale:** the light sinks out of the sky over the stones while the camera looks up and the music hushes;
  after your choice it lifts away (stay) or swallows the screen (go). `--finale`, `--snow` dev flags.

## 2026-12-04 - Polish pass: messages, conversations, voices, first minutes

From playtesting feedback:
- **Messages** moved bottom-left, max three, hidden during conversations/notes. Same-kind messages replace each
  other ("Town spirit +3" -> "+5", "Radio: ..."), identical ones show "x2" instead of stacking. Next-step
  messages removed (the tracker glows instead).
- **Achievements** (favours done, collections complete, skill levels, fair wins) get their own card at the top,
  one at a time, with a fanfare. **Secrets** use the same card with a soft twinkle and no counter - they're
  optional extras. `EventBus.achievement(title, detail, kind)`.
- **First minutes:** a real bug made birds and rabbits befriend you while you stood at the bus stop (they ate
  food lying around and that counted as *you* feeding them), causing two skill level-ups in 10 seconds. Only
  food you've handled builds trust now. No chapter-1 toast (the letter covers it), no Day-1 events toast.
  Measured with `--asnew --logtoasts --fixed-fps 60`: the first two minutes now show just the opening title.
- **Conversations:** Chat (E) / one favour button when relevant / Goodbye (Esc). Chat picks the topic itself.
- **Voices:** each villager has their own synthesised syllable set: formants (timbre), brightness, breath,
  vibrato, syllable length and lilt, as well as pitch and pace.
- **Ending** no longer needs the strange-stones collection: *Return Address* is now an optional chapter.
- Mistake on the way: a text splice cut 15 core SoundBank functions; restored from the last git commit.

## 2026-12-04 - Villager voices (babble)

No text-to-speech: each villager babbles in a synthesised voice. `SoundBank` builds ten syllables (five vowels from
formant-weighted harmonics, plain and with a consonant click); the vowel comes from the letters being typed, the
pitch and pace from the villager's profile (`voice_pitch`, `voice_speed`), questions lift at the end, punctuation
breathes. Dialogue window + speech bubbles (positional, 22 m). New "Voices" bus and slider. `--voicesample` renders
all voices to a WAV (peak -6 dB, no clipping).

## 2026-12-04 - Milestone 16: A Wider World

**Built:** seasons (visual, weather, crops, fairs, dialogue), the Museum (collections finally *do* something:
they draw visitors and income), Teddy and *Project Lantern* (the reveal that 'managed decline' began as a
1977 cover-up of the lights - tying the town's decline, the mystery and the revival together), the Signal Hut,
Beryl's Garden.

**Problems on the way**
- Two quests waiting on the same villager (chapter 3 and *Project Lantern* both on Juniper) needed two
  conversations; `talk_line` now settles all of them at once.
- The post round could address Teddy before she'd arrived; inactive villagers are skipped.
- The garden first read as scattered crates (and a screenshot camera sat at ankle height on the raised
  pad); smaller mossy wall stones, leafy flower clumps, and the arch turned to face the trail.
- Museum paintings were inside the wall's thickness; postcards lay flat and invisible - pinned to a board.

**Tested:** storytest (seasons, museum, donations, Teddy, both new favours), selftest, save round-trip, bench
239-311 fps.

## 2026-12-04 - Milestone 15: Work & Play

**Goal:** a satisfying money loop that connects what already exists: grow → cook → sell → upgrade,
plus a reason to talk to everyone (post rounds) and a weekly highlight (the Harvest Fair).

**Built:** crops and seed packets, `Progress.RECIPES` + `KitchenUI` stove, stall capacity / daily
demand / locked prices, data-driven upgrades on the board's "Your Business" tab, post rounds with
named parcels (NPCs only accept their own), the Harvest Fair event and judging, 4 new props
(dish, seed packet, harvest pumpkin, parcel), 4 secrets, `--farmdemo`.

**Problems on the way:** code-built collision shapes had auto-generated names, so `get_node("CollisionShape3D")`
failed when toggling beds; the screenshot demo marked crops as planted on a negative day (= "empty").

**Tested:** storytest (now ~70 checks incl. upgrades, crops, cooking, post, fair), selftest, save round-trip
(upgrades, beds, stove, rack and fair entry all restored).

## 2026-12-04 - Milestone 14: Light & Atmosphere

**Audit:** sky colours were keyed to clock hours, but the sun sets at exactly 18:00, so "sunset" colours
lit a sun that had already gone; stars came out at dusk; midday was flat and pastel (sky ambient
too strong for the sun); trees didn't move; water was a tinted transparent sheet.

**Built:** elevation-driven palettes, shader globals, new sky/water/grass shaders, `foliage.gdshader`,
`ForestAtmosphere` (light shafts + motes), ACES, soft and moonlit shadows, aerial perspective, dawn mist.

**Problems on the way**
- Water helper used `INV_PROJECTION_MATRIX` inside a function (not allowed) - passed in as a parameter.
- Switching ambient from sky to a flat colour made noon *brighter*; daytime ambient energy cut to 0.2.
- Light shafts near the camera, leaning far towards a low sun, became long thin streaks across the
  sky. Fixed with a clamped lean, shorter shafts, near/far fades and an edge-on fade.
- Water at grazing angles reflected almost pure horizon and looked like ice: reflection capped.

**Tested:** selftest, storytest, save round-trip, bench; before/after screenshots at dawn, noon, sunset,
woods, night and the lake.

## 2026-12-04 - Milestones 11-13: Story, People, One Cast

**Direction:** the game now has an identity - *a struggling countryside town you help rebuild while
making a life and uncovering its secrets.* Audit first: the systems were strong (villager AI, gossip,
events, saving, mystery chapters 1-2) but there was no reason to do anything, NPC talk was a fixed menu
of profile strings, and villagers still used the code-built bodies.

**Built**
- `Story` autoload driven by `data/story/story.json` (no hardcoded quest scripts). Goals are short
  strings; state goals (places, secrets, flags, stages...) tick themselves off in `check()`, event goals
  (`talk:`, `give:`) come from the dialogue window and `NPC.receive_gift`. Rewards: coins, spirit, hats,
  homes, affinity. Saved under `"story"`.
- Premise: R.'s letter + the deed to Hollow Farm. The old mystery chapters became story chapters 3 and 5;
  the long-teased "radio starts to sing" is chapter 6, with a stay/go choice (`Finale`).
- `RevivalWorld`: the Town Board (replaces the notice board's Readable, keeps its notices), the farm
  ledger, and what projects change. Farm beds and the stall reuse `Progress` (bag, coins, XP).
- `CallbackInteract`: an Interactable with function-supplied prompt/action, for code-built things.
- `DialogueBank` + `data/dialogue/*.json`: conditional, weighted, non-repeating lines; tiered "about me";
  opinions; story-aware NPC-NPC chats. The old `NPCProfile` strings stay as fallbacks.
- NPCs on `CharacterModel` (kept the hidden code rig for head-look/props, like the player). New
  `CharacterModel.resolve()`, `hand_anchor()`, `play_once()`; extra bodies from `assets/models/characters/`.

**Bugs fixed on the way**
- Chapter 1 started twice on a new game: `Progress.reset()` emits `changed` before `Story.reset()`.
  `Story` now ignores checks until `begin()`.
- The notice board showed "TODAY - Market Day" twice: TownEvents captured its base text after an
  hourly update had already prepended to it. Captured in `_ready()` now. (Pre-existing.)
- Bland shared "Morning." lines out-weighted villagers' own lines; removed, and the weighting softened.

**Tested:** `--selftest`, save round-trip (`--savecheck`), new `--storytest` (all 40+ checks, both endings).

## 2026-12-04 - Milestone 10: Polish (part 2) - the new character

**Built**
- Two CC0 character models from Quaternius' "Ultimate Animated Character Pack" (`Casual_Male.gltf`,
  `Casual_Female.gltf`, ~2 MB each, downloaded by the user from the author's Google Drive after an
  automated download hit Drive's quota limit). Self-contained glTF: 23-bone skeleton, 17 animations.
- `CharacterModel`: loads a body, scales it to 1.9 m, turns it to face -Z, loops the locomotion clips,
  and picks Idle / Walk / Run (paced to speed), Walk_Carry / Run_Carry, Jump in the air, the end of
  SitDown for sitting and cycling, and a tilted Walk for swimming.
- `HeadTurn` (a SkeletonModifier3D) adds the look-at glance on top of the animation.
- Hats and the backpack hang on bone anchors computed from the mesh's bind poses; the beanie scales to
  the model's head. Skin and shirt are recoloured (the files store skin as near-black).
- `PlayerVisual` keeps the code-built rig running hidden (footsteps, look direction); "Classic" body
  still available. Body choice in the bag's Outfit tab; saved.

**Tested**
- Self-test: animations chosen per state (Idle, Walk, Run, Walk_Carry, Jump, SitDown), switching to
  Classic and back, the hat following the model; every earlier milestone check and the save round
  trip still pass; editor loads cleanly. Screenshots: both bodies, from behind (backpack), on the
  bicycle, on a bench.

**Bugs found & fixed**
- Near-black skin from the files -> recoloured in code.
- Hat crooked and off to one side (anchored to the skeleton's rest pose, which isn't the modelled
  pose) -> anchored with the skin's bind poses instead.
- Sinking into benches when sitting -> body lifted while seated.

**Known issues**
- No swim or cycle animations in the pack (approximated). Villagers still use code-built bodies.

## 2026-12-04 - Milestone 10: Polish (part 1)

**Built**
- `Weather` autoload (clear / cloudy / rain / fog, re-rolled at 6:00 and 14:00 from a "what follows
  what" table; day 1 is always fine) blending cloud, rain and fog amounts over game time; saved.
  DayNightCycle greys the sky, raises cloud cover, dims the sun and thickens fog. `WeatherView`: rain
  particles following the player, a synthesised rain loop, the ground darkening and getting glossier
  when wet. Reactions: villagers score outdoor activities much lower in rain (Gerald and Ada still
  fish), birds shelter, frogs come out by day, fish bite 30% sooner, fireflies hide.
- `Music` autoload: four instruments synthesised at startup; a melody random-walks a scale over a
  chord progression, with bass and pads. Moods: title, day, evening, night, rain, cove (with a shanty
  bass). Plays in sessions with quiet gaps; hushes near Lantern Night's own tune.
- Audio buses ("Music", "Effects"); waves near the sea; wind rises with bad weather.
- Settings: master/music/effects volume, text & menu size (UI scale), tap-to-run, key rebinding for
  14 actions with reset; settings panel scrolls; checkboxes made readable.
- Animation: shared look-at for the head (player looks at the aimed object; villagers glance at you
  or whoever they're chatting with) and idle breathing.
- `--bench` (windowed, vsync off): FPS, worst frame and draw calls at 8 spots. 2 new secrets (69).

**Tested**
- Self-test: fewer villagers outdoors in rain (18 -> 12 over 3 replans), birds sheltering and frogs
  out in daytime rain, rain particles + fog density, the rainy bench secret, weather saved, music
  instruments and the cove mood, rebinding Jump to K and back, the head turning to face a target
  (0.83 -> 1.00). All earlier checks pass; save round-trip passes; editor loads cleanly.
- Benchmark: 274-396 fps, worst frame 4.7-8.3 ms; the cove draws ~780 calls vs ~1,300-1,500 in the
  home valley thanks to streaming. No optimisation needed on this PC.
- Screenshots: rain in Fernhollow, fog over the lake, the new settings.

**Bugs found & fixed**
- Settings checkboxes were light text on a light button style (unreadable) -> flat, light text.

**Known issues**
- The placeholder character remains until a CC0 character can be downloaded (needs your OK).
- No seasons yet. The music is pleasant but simple (it's made of four synthesised instruments).
- The controls hint on screen shows the default keys even after rebinding.

## 2026-12-04 - Milestone 9: Expansion

**Built**
- Terrain: the grid now reaches 320 m further east and is described as `valleys` (rectangles); mountains
  rise with distance outside them, and roads still cut passes. A round sea bay (a 70 m "lake"), new flat
  pads, the Eastern Pass road from Hollow Farm, the cove's lanes and a path to the lighthouse.
  Nature scatter and the invisible world edges follow the wider map. The carrot patch moved off the new road.
- `BrindleCove` builder: Harbour Master's house, The Salty Kipper (Nell's shop, 9-17), Nell's cottage,
  Seaview Cottage (for sale), the keeper's house; furniture; a striped lighthouse whose beam sweeps at
  night (and tilts upward once the beacon is lit); a 30 m jetty; bobbing boats; benches, lamps, barrels,
  lobster pots, a signpost and a bus shelter. Villager places (work, fishing, stargazing, visits) and
  waypoints generated along the new roads. Discovery zones for the pass, the cove and the lighthouse.
- Villagers: Captain Ada Marsh, Nell Penhallow, Wendell Strand (profiles in data/npcs). A "cove" area.
  "Practically a Local" now only needs Fernhollow's six; "Salt of the Earth" covers the cove's three.
- `RegionStreamer`: each location group sleeps (hidden, processing and physics paused) when you're far
  away and wakes as you approach. Waits until villagers have mapped their routes.
- Fishing: 13 species with water type, rarity, night-only fish and weight ranges; a fish log (bag ->
  Skills) with best weights; prices by species; Fishing skill makes rare fish likelier.
- `Pastimes`: Route 0 bus stops in both valleys (runs once you've walked to the cove; 4 coins, 35 min);
  the bicycle (Mabel sells it; faster, no jumping, hops off at water; parked spot saved); flat stones
  restocked on the lake shore and the beach; Nell's fish counter (pays 1.5x, sells bedrolls and a sou'wester).
- Stone skipping (`flat_stone.gd`) with a personal best; the bedroll (`bedroll.gd`) to sleep anywhere at
  night (autosaves). Riding pose in the shared character animation. 9 new secrets (67 total).

**Tested**
- Self-test (all milestones): cove ground and sea depth, the pass road's highest point (3.5 m), 10
  villagers / 65 waypoints / 5 cove houses, meeting the cove folk, discovering the pass and the cove,
  streaming (Fernhollow sleeps in the cove; the cove sleeps back home), Nell's prices, the bedroll,
  buying Seaview Cottage, the bus both ways, mounting/dismounting the bike, fish species and the log,
  a 6-skip stone, sleeping out. A separate launch loads the save: bike, fish log, skips and homes return.
- Villager day: Ada fishes at dawn then works the harbour; Nell opens the shop 9-17; Wendell sleeps by
  day, keeps the light at night and stargazes at dawn. Editor loads cleanly.
- Screenshots: Brindle Cove, the lighthouse at night, the Eastern Pass, riding the bicycle.

**Bugs found & fixed**
- Water tried to push objects in a sleeping region (engine error) -> sleeping objects are skipped.
- Wendell walked four hours to Fernhollow's Market Day -> town events ignore villagers over the pass.
- The lighthouse was just outside the "cove" area -> area widened.
- The rider sat in front of the saddle -> bike shifted back, lean reduced.
- One untyped colour pick stopped a script compiling (caught on the first load).

**Known issues**
- The new pass and pads reshuffle where trees grow across the whole map (it's procedural).
- Region streaming hides and pauses places but keeps them in memory; true loading from disk would be
  needed for a much bigger world.
- The cove's villagers don't visit Fernhollow (and vice versa) - it's a long walk.

## 2026-12-04 - Milestone 8: Progression & Properties

**Built**
- `SaveGame` autoload: a single readable JSON save. Items that came with the world are tagged when it
  loads, so a save records which were eaten/burned (removed on load), which moved (put back, even out of
  drawers), what kind they've become (baked apple, bucket of water) and new things you made (spawned).
  The clock is replayed forward so villagers and town events catch up. The beacon has a quiet restore.
- `Progress` autoload: coins (start with 20), a 16-slot bag, skills with XP and perks, homes, furniture
  storage + placements, hats and jackets (with procedural hat meshes and jacket colour overrides).
- `Homes`: the cabin is claimed by reading R.'s letter; the corner house is bought (door unlocks, FOR SALE
  becomes HOME, the deed is filled in, the town gossips). Furniture placement with a see-through preview
  that only works on floors inside your home or yard; X packs things back up.
- Mabel's shop at the General Store counter (`ShopUI`), the bag window (`BagUI`), both built on a small
  `MenuWindow` base. HUD shows coins and a side hint. Q to bag, I/Tab to open the bag, X to pack up.
- Skill hooks: fishing (bites sooner, fewer boots), cooking (cooked food sells higher), foraging (coins
  from small finds), animals (trust grows faster). 4 new secrets (58 total) and two reward hats.
- Title screen: Continue (shows the day and time) and New Game (asks twice). Test runs use a separate
  save file (`devtest`) so they never overwrite a real save.

**Tested**
- Self-test: bag in/out, selling, buying food/furniture/hat (hat mesh swaps), claiming the cabin,
  placing + packing up + re-placing a chair, buying the house (door unlocked), all skills up, saving.
- A separate launch loads that save and checks: time, coins, bag, homes, furniture in the world, hat,
  skills, collections, small finds, telescope/pod, Ginger the pet, villager friendships, the gifted apple
  staying gone, the beacon still lit, collected collectibles gone. All match. Earlier milestones' checks
  pass; villager day unchanged; editor loads cleanly.
- Screenshots: shop, bag, the top hat, the title screen's Continue.

**Bugs found & fixed**
- None that reached a test run this time (lambdas in button rows were rewritten as bound functions up
  front to stay on the safe side of Godot's parser).

**Known issues**
- One save slot only. Villagers resume their routine on load rather than their exact positions.
- Mabel isn't always at the counter right after loading or skipping time (the shop then runs on the
  honour system, which works the same).
- Furniture can be placed overlapping other furniture.

## 2026-12-04 - Milestone 7: Exploration

**Built**
- `Collectible` + collections in `DiscoveryManager` (6 pressed flowers, 6 old postcards, 5 strange
  stones). Completing a set unlocks a secret. Flowers glow faintly; the moonpetal only exists at night;
  the water lily floats on the lake; stones glow at night, brighter once the beacon is lit.
- `Exploration` manager: the Fairy Ring glade (step in at night and lose an hour), R.'s Lookout (deck,
  telescope, bench, sign) up a new trail past the hidden cave, and the Scorched Clearing in the
  north-east woods with a half-buried pod.
- Mystery chapter 2: with the beacon lit and all five stones, the telescope (at night) shows the light
  over the clearing and drops a beam onto it; the pod then opens with R.'s letter. Before that, the
  telescope and pod give hints. The Visitor has two new hints.
- `WildFinds`: each new game places 6 of 8 small hand-made scenes (lost backpack, old campsite, picnic,
  cairn, birdhouse, hollow log, hat on a stump, wayside shrine) at random spots that are away from roads,
  water, towns and trees.
- Story notes: R.'s star chart (points to the Lookout), the farm calendar, a child's drawing in the barn.
- Pause menu Collection tab. Terrain: 3 new flat pads, 2 new footpaths. 7 new secrets (54 total).

**Tested**
- Self-test: 17 collectibles sit on the ground correctly; the telescope refuses to reveal with 4 stones
  and reveals with 5 (camera returns to the player); the pod stays shut before and opens after; all three
  sets complete; the fairy ring takes an hour; R.'s Lookout is discovered; walking into a small find
  counts it. Ran with several seeds. All earlier checks pass; editor loads cleanly.
- Screenshots: fairy ring at night, R.'s Lookout, the scorched clearing, a hollow log small find.

**Bugs found & fixed**
- Two untyped array picks stopped the scripts compiling (the test run then hung instead of quitting).
- The telescope was too thin and hidden behind the bench -> chunkier, moved to the front of the deck.
- The deer feeding test was "failing" because small finds can drop food near the herd and the deer
  (or a rabbit) went for that first. That's how it should behave, so the test now allows for it.

**Known issues**
- The new pads and paths reshuffle where trees grow across the whole map (it's procedural).
- Collections and small finds reset on returning to the title screen (saving is Milestone 8).
- Small finds can occasionally land in a spot that's hard to see from a path; that's part of the fun.

## 2026-12-04 - Milestone 6: Wildlife

**Built**
- `Species` (scripts/wildlife/species.gd): one data table for every animal (speeds, fear distances when
  you run / walk / stand still, diet and favourite food, trust needed to hand-feed, waking hours,
  habitat) plus code-built low-poly bodies with animated legs, heads, tails and wings.
- `Animal`: one script for all species. States: wander, flee, seek food, eat, follow, stay, sleep,
  fly, carry, perch. Trust 0..1 (food up, scares down) -> friend at 1.0 -> adoptable strays become pets.
  Precise ground raycasts near the player so pets can follow you indoors.
- `AnimalInteract`: pet, offer food (refused if trust is too low), adopt, stay / come along, plus
  quacking, kissing frogs and an owl that turns its head right round.
- `Wildlife` manager: spawns 6 deer, 2 foxes, 5 bird flocks, 2 cats, a stray dog, 7 frogs, an owl on a
  dead tree, 2 more rabbits; the fox den (thief stashes stolen things there); the farm carrot patch
  and bread spots, restocked every morning; field guide spotting; birds landing on a still player;
  the white stag at dawn.
- Animals react to each other (prey vs fox/dog/cat/Biscuit) and to villagers.
- Carrot and bread items, synthesized animal sounds (meow, purr, bark, yip, ribbit, snort, flutter,
  munch), Journal Wildlife page, "adopt" gossip, new gift reactions. 8 new secrets (47 total).
- The M1 `Critter` script was retired; rabbit and duck scenes now use `Animal`.

**Tested**
- Self-test: deer refuse food from a stranger's hand, then eat it from the ground once you back off;
  hand-feeding after trust; befriending; adopting Ginger, catch-up teleport, stay; the town gossips
  about it; the fox steals a boot and stashes it at the den; owl/frog interactions at night; owl hidden
  by day; a bird lands on your head; the white stag vanishes; full field guide. All earlier milestone
  checks still pass, villager day is unchanged, editor loads cleanly.
- Screenshots: deer herd, town birds, Ginger at the farm, fox den at night, the owl.

**Bugs found & fixed**
- Crash reactions were ignored because "no source" matched "not carrying anything" (null == null).
- Grazing animals never noticed food until they finished grazing -> they now look while resting.
- The fox kept re-stealing things from its own den (height difference fooled the distance check).
- Songbirds and the owl were too tiny to see -> drawn a bit larger than life.

**Known issues**
- Animals walk through walls and fences (they're kinematic, not physical); pets can clip into houses.
- Pets, trust and the field guide reset on returning to the title screen (saving is Milestone 8).
- Squirrels, visible fish and drinking are left for later.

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

## Swim fix + character pack bodies
- Swimming no longer goes backwards (body tilt sign): face-down, head first.
- 18 bodies from the Quaternius character pack in assets/models/characters/: villagers now each wear their own (Silas the sailor, Teddy in a suit, Rowan in a chef's hat).
- Outfit tab offers extra player bodies (Weekend, Hiker, Ranch Hand A/B/C) when the files are present; cowboy hats replace the beanie.
- Cow.gltf / Pug.gltf are people in animal-head costumes, not animals: not used.
- Dev flag --selfie: camera in front of the player for outfit screenshots.

## Milestone 17 - The End
- The finale's choice now leads (Continue) into an epilogue: camera shots of the square, farm, people, projects, the cove and the hill, captions chosen from friendships/projects/ending. Then The End with stats and credits; Keep playing or Title screen. Story flag `the_end` marks the save Completed.
- Goal line on the Town Board / pause menu; Everything tab with a 100% list.
- Storytest checks the epilogue cards, goal line, Completed save and the 100% list (both endings pass).

## Fishing from the rowboat
- F in the boat (rod in bag; getting in while holding the rod stows it). Rod + sagging line + float; catches go straight to the bag. Deep water (sea floor below -4 m) adds Bay Cod and Old Gnasher the Conger; secret `deep_water`. Rowboat.place() now stops the boat.
- Epilogue verified by real E presses (`--epilogue=stay --epilogue_keys`): all shots, Completed save, Keep playing restores control.

## Animals and vehicles in the character style
- AnimalModel (scripts/wildlife/animal_model.gd): imported animated animals for deer/stag (whitened, faint glow)/fox/dog, chosen in Species.build_visual when the file exists; Idle/Walk/Gallop/Eating/rest clips driven by Animal._animate; the mouth is a bone attachment (fox thief still carries things). Biscuit uses it too.
- FarmAnimals (scripts/world/farm_animals.gd): horse, 3 sheep, pig wandering at (100, 59), pat with E.
- VehicleModel (scripts/world/vehicle_model.gd): bike (wheels re-pivoted to spin), barn bus (painted Route 0 yellow by material name - the FBX packs import white), rowboat.
- Fixed: the epilogue's farm and hill shots aimed at the map origin (location parents have no position).
- Cow.gltf wasn't downloaded (Wolf.gltf was, unused). Bench 200-280 fps.
- Dev flag --lineup[=Clip]: every animal model in a row.

## Dot Mercer and Route 0
- RouteZero (scripts/regions/route_zero.gd): the Depot by the bus stop, Dot (data/npcs/dot.tres, data/dialogue/dot.json) active at stage Home (flag dot_home). Favour route_zero in story.json -> flag bus_runs: barn bus hidden, Route0Bus parked at the stop (E to ride), Pastimes.ride_bus free with Dot's lines.
- Two bulbs in the barn so the bus can be seen. Epilogue line for Dot. Dev flag --flag=a,b.

## Riding Clover
- RideableHorse (scripts/activities/horse.gd) uses the player's mount slot (player.bike); mounts can now set ride_speed/ride_sprint/can_jump/wet_depth/wet_message/ride_hint/seat_lift/ride_kind, read by the controller, interactor and visuals.
- PoseTweaks saddle pose (astride, hands on the reins, trot bob). Horse model scaled to 2.5 m. Secret saddle_up. Dev flag --horse. Storytest rides 21 m at a gallop.

## Bug and polish sweep
- Cave: staggered outer boulder ring + tunnel roof fillers - no more daylight through the walls.
- Square: flower boxes in a ring round the fountain (diagonals, clear of paths).
- Well: keeps food/junk, spits back anything else (keys, rods, quest items, furniture) - no more lost one-offs. Selftest checks it.
- Horse: RideableHorse.clear_ahead slides along walls (rays from her chest); storytest gallops at the barn and stops 1.4 m short.
- Tips: Dot's arrival, and the Everything tab after the end. Epilogue caption box fits its text. Selftest no longer warns about intentionally hidden prompts.

## Bug and polish sweep (2)
- Saving while riding Clover used to fail (the save asked the horse for a bike's `remember()`); fixed. Clover is now saved (`Progress.horse`: spot, facing, ridden) and put back on load - beside you if you saved in the saddle.
- Villagers carry on after loading: each saves what they were doing (`NPCBrain.snapshot()`: activity, POI index, time left, arrived, spot); `resume()` puts them back on the same bench / fishing spot / job (or walking there from where they were), once NPCManager has listed the town's places. Falls back to the normal routine when it no longer fits. Savecheck: 5 of 6 resumed (the 6th is the Visitor, hidden by day).
- Doorways: the first villager through used to close the door in the face of the one coming the other way (then they "hopped"). Doors now stay open while anyone is within 2.2 m; two villagers meeting head-on keep right, and one waits ("after you") for up to 3 s. Storytest stages Mabel and Gerald in her doorway: 0 hops. `NPC.hops` counts stuck-hops. Dev flag `--doorway`.

## Riding poses, sound levels, waddles, the arrival cutscene
- Riding IK: mounts provide `rider_targets(crank, trot)` (world points: seat, feet, hands, knee/elbow bend, lean). PoseTweaks `_ik_pose` reaches each limb with two-bone IK (each limb takes the target on its side); PlayerVisual lifts the model so the Hips bone sits on the seat; bike/horse place their saddle under the rider's hips. Bike model shrunk to 1.45 m (pedals/grips/saddle from measured part bounds); Clover's saddle/reins follow her Torso2/Neck1 bones; rowboat oars got inboard grips, blades now dip (rotation.z sign was flipped - blades were in the air), hands on grips (or on the rod while fishing).
- Sound: `SoundBank._loudness_gain` measures each sound's RMS/peak and turns loud ones down to -21 dB RMS (loops -25, baked in), peaks under -3 dB; same-sound throttle (45 ms, max 5 at once); HardLimiter (-1.5 dB) on Master. Ambience wind/waves rebalanced. `--soundcheck` prints the gains.
- Sheep/pig (no Walk clip): procedural waddle in AnimalModel._process instead of the Jump clip as a walk; "Hop" on a pat. Clover uses Gallop_Jump when jumping.
- Cutscene (scripts/story/cutscene.gd): letterbox, captions, own camera, HUD hidden, controls locked, [Space]/[E]/[Esc] skip, `run(length, step)` timelines. `play_arrival()` on a new game: R.'s letter -> Route 0 up the south road -> the stop -> U-turn away -> title. Storytest checks it locks, skips and hands back. Flags --intro, --side[=d] --sidepos=x,z,yaw.

## Project reveals and Route 0's first run

- `Cutscene.play_reveal(id)`: after you fund a project (and close the board), a 7-second camera arc round what changed, captioned with the project's "done" line. Spots for all seven projects. Tests and `--noscenes` skip the automatic ones.
- `Cutscene.play_first_ride(bus, arrive)`: the first time Dot drives you out of Fernhollow, the doors shut and the bus pulls away up the road; you arrive at the cove on the fade. Flag `route0_first_ride` (saved with the story flags).
- RegionStreamer wakes regions around the cutscene camera, so far shots (the cove) are drawn.
- Fixed: timeline lambdas reassigning captured locals (they reset every frame in GDScript), so the intro's door sound repeated; now a dictionary.
- Fixed: a time skip re-planned villagers whose brains were paused (broke the staged doorway test).
- Storytest: reveal and first-ride checks. Dev flags `--reveal=<id>`, `--firstride`, `--noscenes`.

## Chapter endings and Dot's return as cutscenes

- Cutscene now keeps a queue of story moments (`queue("project:<id>" | "chapter:<id>" | "dot")`), played once nothing is locking input. `play_moment` dispatches; `_orbit` is the shared slow camera arc.
- `Story.chapter_done` + `Story.chapter_scenes`: while a Cutscene player is listening, finished main chapters (not the finale) get a scene (CHAPTER_SHOTS: farm, square, Lookout Hill, the town from above) instead of the HUD big title.
- RouteZero queues the "dot" moment (depot, lights on) instead of a title when she moves in.
- Storytest plays and skips project:square, chapter:decline, chapter:signs_of_life and dot. Dev flag `--moment=`.

## Villagers resume rounds after loading

- `NPCBrain.snapshot/resume` now cover `deliver` and `fetch_water` (set off again from the saved spot) and save an outdoor `socialize` as `idle` where they stood (a chat needs both people).
- Storytest check: Otis saved mid-round carries on delivering.
- Screenshots of the chapter 3 and 5 scenes on Lookout Hill.

## Fair results scene, red squirrels, jumping fish

- Cutscene moment "fair": RevivalWorld queues it at 4 PM on a fair day when you're within 140 m of the fair table (else the old title + message). `Cutscene.fair_text` carries the verdict.
- Species "squirrel" (Red Squirrel): `_quadruped` with "tufted" ears, "plume" tail and new `leg_w`; hops, tail flick, eats apples/bread, afraid of cats/dogs/foxes, sleeps hidden at night. Four spawns in `Wildlife.SQUIRRELS`, spawned last so older animals keep their saved names. Added to `Species.GUIDE` (10 species).
- `FishLeaps` (scripts/wildlife/fish_leaps.gd): a pooled fish arcs out of deep water within 42 m of you every 7-16 s (3-7 s at dawn/dusk), with splash sounds, an expanding ring and a spray burst.
- Dev flags `--frame=<species>`, `--leaps`, `--leapat=x,z`; storytest plays the fair moment.

## Frozen lake, skating, ice fishing, bait

- `FrozenLake` (scripts/world/frozen_lake.gd): in winter (or `--ice`) a disc of ice with cracks and drifts over lakes[0], collision on layer 1, low-friction physics material, lake water mesh hidden, ducks hidden and paused. Lifts the player out if they'd be under it. `hold` keeps a hand-set state (tests). Announces freezing / thawing (not in the first seconds after loading).
- Player: `skating` when on the ice: target speed x1.2, accel 1.6 with input / 0.45 without (a long glide). PlayerVisual feeds a slower stride (still when gliding), leans forward and sways. Secret `on_thin_ice` (6 s of skating at speed).
- Fishing rod: on the ice it casts into a hole in front of you; casting from the shore onto ice gets a hint. FishLeaps never jump through ice.
- Item `bait` (Nell, 2 coins): used per cast if in the bag; bite timer x0.55, no boot, rare fish weight x1.8 (`Progress.pick_fish(..., bait)`).
- Storytest: stand + glide on the ice (2.9 m after letting go), ice fishing with bait.

## Polish: floating things, hats, shadows, jump, Clover's owner

- Pumpkins (pumpkin.tscn, crop_pumpkin.tscn): collision is now a squat cylinder matching the mesh (the sphere was taller than the squashed mesh, so they hovered ~6 cm).
- Gull Rock: workshop walls, bench legs and tripod carry 1.2 m footings down into the island (`WORKSHOP_WALLS`), pine trunks rooted 0.9 m deep - the low-poly island surface dips between vertices.
- Hats: `CharacterModel.own_hat_surfaces()` finds a body's modelled hat (materials named Hat*, or the pirate's tricorn). NPCs on such bodies hide our code-built hat/cap/bun and recolour theirs with `hat_color` (a lighter band for the second surface); the player hides theirs on such outfits. Beards moved to their own FaceHolder.
- Shadows: directional shadow map 8192, soft filter quality 4 (positional 3), `directional_shadow_blend_splits`, normal bias 1.4, bias 0.04, fade from 80% of 120 m, for sun and moon.
- Jump: `jump_velocity` 6.3 -> 4.7 (about 1.1 m instead of 2 m). Mounts can set their own (`RideableHorse.jump_velocity = 5.8`).
- Clover belongs to Hattie: `may_ride()` needs flag `clover_ok` (or the `saddle_up` secret from an older save). Before that E pats her (first time: flag `clover_met`, the brass tag), or with an apple in hand offers it (flag `clover_apple`). New favour "Clover" (Hattie, requires `flag:clover_met`): apple, then tell Hattie -> `clover_ok`.
- Dev flag `--folk[=ids]`; storytest checks Clover's permission flow.

## Polish 2: a float audit, cove dock posts, Shadows setting, mushroom steps

- `--floatcheck`: wakes every region, waits for physics to settle, then raycasts under every prop body's mesh bounds and lists anything with more than 12 cm of air under it. 303 bodies: real ones fixed (the cove jetty's posts stopped short of the sea bed - dock posts are now 6 m), the rest are things that are meant to be there (ducks and the water lily on water, hopping rabbits, a drawer in its dresser).
- `Settings.shadow_quality` (0/1/2, saved): sun shadow map 2048/4096/8192 and soft filter low/medium/high; a "Shadows" drop-down in Display settings (`SettingsPanel._choice`).
- The lower jump made the Mushroom Grove's caps (2.7 m) unreachable, so "Boing" was lost. Each giant mushroom now grows three toadstool steps (0.85 / 1.65 / 2.4 m) curling round the stem on its uphill side, the top one outside the cap's rim. `--reachtest[=jump velocity]` hops a bot up each mushroom: all three reached and bounced with the 4.7 jump.
- Checked: well rim 0.85 m, fox den 0.8 m (fine); the player's soles sit within 1 cm of the floor (the "sunk in the ice" look was the shoe in its own shadow).
- Dev flags `--floatcheck`, `--reachtest`, `--solecheck`.
- Tick boxes in Settings had no visible box on the dark panel (the theme had no check icons): `UITheme._tick_icon` draws a cream outline / gold box with a tick.
- Re-ran `--floatcheck`: the dock is fixed; the 11 left are all meant to be there (ducks and the lily on water, rabbits mid-hop, a drawer inside its dresser, the island over the sea bed).

## Polish 3: a screenshot tour

- Toured town, farm, cabin, campsite, Lookout Hill, the cove, the lighthouse and the bus stop at 10:30.
- Building signs on low buildings (under 3.4 m) sit just above the door on a slimmer board with smaller text: "THE SALTY KIPPER" was cut off by the roof overhang.
- Scattered rocks are seated on the lowest ground under their footprint (4 samples at 0.85 x size), so on steep mountainsides the downhill edge no longer hangs in the air. No extra RNG calls, so the world layout is unchanged.
- `--shadows=0|1|2` (this run only). Bench: low 209-255 fps, medium 206-249, high 193-244.

## Polish 4: conversations and panels

- Toured interiors (shop: fine; the lighthouse keeper sleeps 6:30-14:00 by design, in the dark) and four places at night (lamps, windows, stars, fireflies all right).
- Conversation camera: swings further round (0.5 rad) and wider (side offset 1.45, distance 3.3), and tilts so the villager's face sits in the upper third of the screen: the angle is measured from the camera's pivot, not the camera (which rises as it tilts and fed back into a runaway). Indoors, when walls push the camera within 1.7 m, the player steps out of the shot.
- UI panels nearly opaque (alpha 0.86 -> 0.94): the world behind made the board and bag text hard to read.

## Polish 5: buns, titles, wording

- Bun/hair villagers on a body that comes with a hat (Mabel, Teddy on OldClassy_Female; Hattie on Worker_Female) have the modelled hat hidden (`CharacterModel.hide_surfaces`) and wear their own look. Head size is now measured without hat surfaces, and buns sit on the measured top of the hair.
- Big titles queue in the HUD: they wait while input is locked (conversations, menus, notes, cutscenes) and play one at a time; a title on screen steps aside while you talk.
- Wording: "1 coin" / "N coins" everywhere (`UITheme.coins`), stove recipes read "2 carrots (you have 2)" (`UITheme.count_of`), the journal's opening line counts your days, the stove mentions "the town fair" (its name changes with the season).
- The early controls reminder no longer peeks out from under the pause menu.
- Dev flags `--shop[=vendor]`, `--kitchen`.

## README cut down

- README rewritten as a ~95-line summary: pitch, one fresh lead picture (`hero_town.png`) and twelve current ones, what's in the game, how to play, short controls, a **To do** checklist, links, credits.
- The old 822-line README is kept whole as `docs/HISTORY.md`; its technical half (how it's built, project structure, every dev flag) is `docs/DEVELOPER.md`. New dev flags go in DEVELOPER.md from now on; the README's To do list is kept current instead.

## Audit 1 (2026-12-07): saves, economy, winter villagers, lost items

Audit method: every automated test (story x2 endings, self, save-reload) plus three simulated villager days (one in winter rain), all output scanned for errors and warnings; then a read of the save/load code, the economy, per-frame code in villagers and animals.

Found and fixed:
- **Saves could be lost in a crash.** `save_game` overwrote the file in place; a crash or power cut mid-write left half a file, which then read as "no save". Now `SaveGame.write_file` writes a `.tmp`, checks it parses, keeps the previous save as `.bak`, then swaps; `_read` falls back to `.bak` if the main file is damaged; erasing a slot removes all three. Test: `--savesafety`.
- **Game updates deleted new objects from old saves.** Loading removed every world object not listed in the save (assumed eaten/burned), including objects added in a later version. Saves now record every object the world started with (`items.known`); only those can be removed. Older saves behave as before until re-saved.
- **Money exploit.** Shop goods (apples, carrots, bread from Mabel) could be stocked on your stall at 1.5-3.6x their price. Bag entries now carry `bought`; the stall sells those at cost. Grown, caught, foraged and cooked goods keep the markup.
- **Villagers fished the frozen lake and fed ducks that had flown south.** `NPCBrain` skips lake fishing / duck feeding when the lake is iced (also when resuming a saved activity); `FrozenLake.near()` asks the season directly so plans made the moment a save sets the date are right.
- **Conversations with someone who leaves** (e.g. the Visitor at the end of their event) stayed open; the window now closes itself.
- **Lost items.** Nothing caught objects that fell through the ground; `ItemSafety` (every 2 s) puts anything below y = -25 back by the player. Story test covers it.
- **Furniture loading** skips damaged or retired entries instead of crashing.

Checked and fine: no runtime script errors in any test or simulation; "leaked instances" at exit are looping sounds still playing when the game quits (harmless); villager avoidance loops over 13 people; animal checks are throttled to 1-2 per second; bench 193-262 fps.

## Audit 2: wildlife, villagers over a week, physics objects

- New `--wildcheck`: tours eight spots at 7:00, 13:00 and 21:00 and flags any animal that's not a number, outside the world, underground, more than 60 m from home, or fleeing for over two minutes. Result: 55 animals, none with problems.
- Seven simulated days of villagers: no errors. Found **very long trips**: when nearby spots were taken, `NPCManager.find_poi` could pick one across the map (Juniper walked to the cove to stargaze and spent the night on the road; 17 h walking streaks in the sim). Now places further than `MAX_TRIP` (140 m) only count when nothing nearer is free. At real speed (`--timescale=40`, which matches the 40x walking cap) villagers walk 7-20% of the day; Gerald 32% and Juniper 29% roam more (in character); Otis 47% (the post round).
- **Thrown things went through walls.** A hard-thrown light object moves further than a wall is thick in one physics step. `throw_carried` turns on `continuous_cd`.
- **Careful placement didn't check for room.** Placing half inside a wall or another object made the physics fling it. `_update_place_target` now tests the shapes at the spot (`_overlaps`) and shows "Can't place it there".
- Note for testing: `--npcday` with `--timescale` above 40 makes trips look longer than they are (walking speed caps at 40x).

## Audit 3: stacked events, clutter, the thieving fox

- All five town events on one rainy day (`--event=market,lost_dog,power_cut,festival,visitor --weather=rain`): no errors; shopping, the festival, the dog search and the Visitor all run.
- New `--clutter=N` (N loose objects around town and the farm). With 400 extra objects the town square still ran at 150 fps. Animals looking for food (and the fox looking for loot) now test distance before anything else instead of inspecting every object in the world: town square 150 -> 159 fps, lake 151 -> 170, farm 173 -> 182 with the clutter.
- The fox no longer steals the logbook (Project Lantern) or parcels (post round).

## The map (removed)

- A map screen (M) was built and then taken out the same day at the owner's request: no map in this game. The key, window, test and picture are gone.

## Things to go and do

- **Toasting marshmallows.** New item `marshmallow` (Mabel, 1 coin): a marshmallow on a stick. Use it on a lit campfire: it goes in on a stick and browns (white, golden from 3.2 s with a soft sizzle, dark, on fire at 7 s); E on the fire pulls it out and you eat it, with a line for each result. Wander off or let the fire go out and it ends itself. Secret `golden_brown`.
- **Bramble bushes** (`CozySpots`, scripts/activities/cozy_spots.gd): nine along the paths; heavy with berries in summer and autumn, E picks a punnet into your bag; they refill each morning. Item `berries` (sell 3), new recipe **Bramble Pie** (2 berries + bread, sells 19) at the stove; both sell from your stall. Secret `bramble_picker`.
- **Snowmen** in winter at three snow piles (the square, the farm, outside the store): four presses of E - base, middle, head, face (a carrot from your bag becomes the nose). They stay until spring. Secret `snowman`.
- **Rope swing** on the east shore of Whispering Lake: E on the rope launches you out over the water, rope swinging behind. Secret `rope_swing`.
- What's picked and built is saved (`Progress.cozy`). The spots are scatter blockers so no tree grows through them. Story test covers all four.
- Fixed while testing: `Player.launch` now gives a real throw ~0.9 s without air braking (`_fling`, steering still works) - the rope swing and the hot-campfire bounce used to stop almost at once. The rope's aim handle is on layer 8 (the interaction ray sees it, the player passes through) - on layer 32 you hit it mid-flight. Bramble bushes look for room once physics is up (`_find_room`) so none sits in a bench; berries sit on the outside of the leaves; snowballs are smooth spheres and the face looks south. Scene-file colours need all four numbers (`Color(r, g, b, a)`), or the scene silently fails to load.
- Dev flag `--cozy=roast|berries|snowman|swing` (`--bush=N` with berries).

## More things to do: mushrooms, kites, fetch

- **Mushroom foraging.** Seven chanterelle patches in the woods (CozySpots `MUSHROOMS`), only in autumn, refilling each morning (`Progress.cozy.foraged`). Item `mushrooms` (sell 3); new recipe **Mushroom Soup** (2 mushrooms + carrot) at the stove; both sell from your stall. Secret `mushroom_hunter`.
- **Kites.** New item `kite` (Mabel, 12 coins; scenes/props/kite.tscn, scripts/props/kite.gd). Hold it under open sky and press F: it climbs on the wind with a sagging string, bobs with gusts (more in rain), and the wind turns day by day. Higher ground, higher kite (about 6 m on the flat, 16 m from Lookout Hill). F again or letting go reels it in. Six seconds aloft by the standing stones is secret `high_flyer`. The flying kite is unshaded cloth, so it never goes black against the sun.
- **Fetch.** Once Scruff is your friend (or pet), anything you throw near him that isn't food (up to 2 kg, within 28 m) gets chased down and dropped at your feet, with a little trust each time. Secret `fetch`.
- Story test covers all three. Dev flags `--cozy=mushrooms` (with `--day=17`, `--bush=N`) and `--cozy=kite`.

## Playtest, 7 Dec

- All automatic runs pass: story test (both endings), self-test, save round-trip, save safety, wildlife tour (55 animals, no problems), a simulated villager day.
- New `--fairplay` bot (scripts/autoload/dev_fairplay.gd) plays with no free coins. Result: Thriving on day 3, the ending possible on day 4 with 3 of 7 projects funded. With `--fairfull` every project is funded by day 17 (stall 264, Mabel 124, post 84, jobs 68, favours 67 coins), town spirit ends at 102. Pacing bugs logged in the README To do.

## Playtest fixes, 7 Dec

- **Pacing.** Stage targets raised: Waking 28, Thriving 60, Home 90 (were 24/42/64). The last chapter also needs 5 funded projects (`projects:5` in its `requires`); the goal line says how many you have. Only the first odd job each day adds town spirit. Fair-play bot: earliest ending day 11 with 5 projects (was day 4 with 3); funding everything reaches Home on day 17. Saves past the old targets may load a stage lower.
- **Intro bus.** It used to U-turn through the pines west of the stop. `LEAVE_ROAD` now pulls north, turns round in the open field east of the road (checked with the new `--areamap`) and heads back down the valley; the shot is longer (25 s) and the camera watches from south of the stop.
- **Beanie.** The flat-topped cone is replaced by a rounded knit hat with a folded cuff (`Progress._hat_mesh("beanie")`), so it covers the hair and leaves no gap at the back.
- **Frame rate.** With D3D12 and vsync the game was locked at 30 FPS on a 60 Hz screen (every other refresh), though it renders at ~200. Vulkan with vsync is a steady 60 and benchmarks the same or faster (200-234 fps), so `driver.windows` is now `vulkan` (Godot falls back to D3D12 where Vulkan is missing).
- New dev flags: `--burst`, `--areamap`, `--fpslog`, `--vsyncmode`, `--maxfps`. A key-pressing play bot was tried and removed (its straight-line walking got stuck).
- **Between chapters.** After "Signs of Life" no chapter was active until the town was Thriving, so the top-right tracker went blank (now about a week of play). `Story.between_chapters_text()` fills it: "Bring Fernhollow back to life", town spirit x / 60, projects funded x / 5. `add_revival` emits `changed` so the count updates.
- README pictures retaken with the new beanie and bus: intro_last_stop, riding_horse, rowing, skating, roasting, rope_swing.

## 2026-12-08 - Playtest 2: first person, notebook journal, cork board, bag grid

- **Intro bus** drives straight on up the road (no turn at all). **Weather:** no rain or fog until day 5.
- **Beds:** an Old Bed in the farmhouse until it's repaired (every home now has one); at 10 PM a nudge to sleep;
  the late-night tip says where; sleeping makes you *well rested* (10% faster until 6 PM).
- **Floating notes:** paper notes (`settle` on PropConfig) drop onto whatever is under them when you come near;
  Ines's postcard and Agnes's notebook (the Gull Rock bench got a collision box) fixed by hand; `--floatcheck`
  now includes thin things.
- **First person** (CameraRig.first_person, Settings.first_person, default on): eyes at the head bone, eased
  height, body drawn as a shadow only (hands' things still show), conversations look the person in the eye.
  V / R3 or the scroll wheel switch views.
- **Holding things:** first person holds them low in view (small things to the right); third person at the chest,
  sized from the collision shapes, no longer floating with the camera pitch. You keep facing your load.
- **Quest card:** top right, chapter name small, *one* next step big, side business and a tip underneath.
- **Journal:** a leather notebook with lined pages; tabs Story / Notes / Achievements / Hidden (???) / Settings /
  Controls. Everything still ??? (secrets, collections, fish, wildlife) lives on the Hidden page.
- **Town Board:** cork board in a wooden frame; notices, jobs, projects and upgrades are pinned paper sheets.
- **Bag:** a satchel with a 6x3 grid of pockets (picture, name, worth); click to take out.

## 2026-12-08 - Quieter weather, new door sounds

- Wind loop 11 dB quieter (-26 dB base, a little more in cloud and rain); rain 11 dB quieter at full strength.
- Doors: the buzzy saw-wave creak is gone. New `door_open` (latch click, soft swing) and `door_close` (swing,
  muffled wooden bump, latch) sounds; lids and drawers use the open one. `--soundexport=a,b` saves sounds as
  .wav in user://sounds and prints their levels.

## 2026-12-08 - Sound audit

- Measured every sound (`--soundexport=all`: level, brightness, start/end jumps). Levels were already even.
- **Bug:** the looping `hum` was played as a one-off by the sky lights, radio, telescope and finale, so it never
  stopped (and after five plays the hum stopped working). New one-off `swell`; `play()` now refuses loops.
- No more pops: every one-off sound gets a 2 ms fade in and 6 ms fade out.
- Rain: a softer mid-toned patter with little droplet taps instead of bright hiss and single-sample ticks.
- Frog ribbit no longer buzzes (rounded pulses); festival tune notes are released instead of cut off.
- Right sound for the job: cooking `sizzle` (campfire and stove, was radio static), a fire `crackle` for the
  marshmallow, a key `unlock` clunk, and Biscuit barks instead of going "boing".
