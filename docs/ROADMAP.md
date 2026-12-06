# Roadmap

Each milestone leaves the game playable. ✅ done · 🔶 partly started · ⬜ not started

**Rule: milestones are worked on in order (1, 2, 3, 4, ...).** Milestone 4 was built early;
Milestone 3 is now being finished before moving on to 5. Small pieces of later milestones
may appear early only when they fall out naturally from the current one.

**Creative direction (from Milestone 11):** *a struggling countryside town that the player helps rebuild
while creating their own life and uncovering its secrets.* Milestones 11-16 follow that direction, in order.

## ✅ Milestone 1 - Playable Foundation (Phase 1 + early pieces of 2, 3, 6, 7)
- [x] Project structure, autoload managers, input map (keyboard + gamepad)
- [x] Main menu with settings; pause menu with Journal / Settings / Controls
- [x] Third-person controller: walk, run, jump (coyote time + jump buffer), swim, sit
- [x] Orbit camera with wall collision and zoom
- [x] Procedural character animation (walk, jump squash/stretch, blink)
- [x] Day/night cycle: sun, moon, stars, clouds, sky colours, lamps & windows light at night
- [x] Hand-designed terrain with roads, hills, lake, border mountains
- [x] Procedural nature scatter (trees, rocks, bushes, grass, flowers, mushrooms)
- [x] Town of Fernhollow (7 buildings), bus stop start, forest cabin, abandoned farm,
      lake & dock, campsite, Lookout Hill stone circle, mushroom grove
- [x] Interaction framework: pick up, carry, drop, throw, push, doors, seats, notes,
      light switches, bed (sleep skips night), radio, bell
- [x] Floating objects in water, impact sounds, procedural sound effects & ambience
- [x] Ambient wildlife preview: rabbits (flee if you run), ducks
- [x] Discoveries (named places) and 18 secrets / easter eggs, tracked in the Journal
- [x] Light overarching mystery seeded through notes, radio, stones and the sky

## ✅ Milestone 2 - World Polish (Phase 2 + more of Phase 3 & 7)
- [x] Item-on-object system (`ItemReceiver`): keys on doors, bucket on well/fountain, water or firewood on the campfire
- [x] Doors with keys and opening hours; shop lights on while open
- [x] General Store interior (shelves, counter, register, key, apples) - open 8:00-18:00
- [x] Corner house interior, unlocked with the key from the store (future buyable property)
- [x] Town props: market stall, picnic tables, flower boxes, notice board
- [x] Faint footpath system; hidden trail behind the cabin to a walk-in crystal cave
- [x] Mystery step: the Strange Fragment + stone beacon at night
- [x] Surface-aware footsteps (grass, gravel, wood, water)
- [x] 5 new secrets (23 total)
- [ ] Replace placeholder character with a free rigged character - needs a download (your OK), moved to Polish

## ✅ Milestone 3 - Interaction Systems (Phase 3)
- [x] Pickup / carry / throw / push / doors / seats (done in M1)
- [x] Using items on objects, keys, first combinations (bucket + well = water) (done in M2)
- [x] Villagers react to thrown objects (done in M4)
- [x] Rotate (R) / tip (G) held objects; precise placing with Right Mouse
- [x] Containers (`Openable`): chest, dresser drawers, cupboard - stored items are frozen children until taken
- [x] Switches (`Switch`): barn lever opens the jammed barn, valve controls the fountain jet
- [x] F uses the held item: fishing rod (cast / bite / reel in), bucket (pour)
- [x] Cooking at the campfire (baked apple, cooked fish); villager gift reactions for the new items
- [x] Dragging heavy furniture (piano, big crate); grippier crates for stacking
- [x] Animals flee from impacts
- [x] Breakable clay pots (`Breakable`), one drops a note
- [x] 6 new secrets (33 total)
- Later ideas: bait, breakable crates, more containers around town

## ✅ Milestone 4 - Villagers (Phase 4 + start of Phase 5)
- [x] Six villagers with homes, jobs, looks and personalities (data-driven profiles)
- [x] Waypoint network auto-linked along roads; route planning through doors
- [x] Daily schedules + utility-based activity choice (personality x needs)
- [x] Activities: sleep, work (store, stall), wander, sit, socialize, shop, fish, garden, stargaze, deliver post, ring the noon bell
- [x] Villager-to-villager conversations (friendly, rivals, couples, night gossip) that change relationships
- [x] Dialogue window: greetings, mood, about me, tips, rumours (change after the beacon)
- [x] Memory of the player: met, talks, gifts, being hit; friendship levels; gifts (apples, the gnome, the fragment...)
- [x] Reactions to thrown objects; speech bubbles; conversation camera
- [x] Cheap far-away simulation; catch-up after sleeping
- [x] Journal "People" section; 4 new secrets (27 total)

## ✅ Milestone 5 - Living World (Phase 5)
- [x] Personalities, relationships, basic memories, NPC-to-NPC chats (done in M4)
- [x] Gossip: witnessed player deeds become news; villagers pass it on in chats; it shifts their opinion; they mention it in dialogue
- [x] Relationships drive behaviour: friends favour benches near friends, rivals avoid each other
- [x] `TownEvents`: Market Day (bunting, shopping), Lost Dog (Biscuit, search + follow + reunion), Power Cut (lights out, fuse box lever), Lantern Night (lanterns, synthesized music, dancing), the Visitor (after the beacon)
- [x] New activities: feed_ducks (ducks swim over), fetch_water (well -> flowers), relax at home, festival, search_dog; notice board arrival lines
- [x] Home life: furniture in every home, villagers sleep in their own beds and relax in armchairs; knocking lets friends in
- [x] Local steering around other villagers and the player
- [x] 6 new secrets (39 total)
- Later: shopkeeper selling things (needs inventory, Milestone 8)

## ✅ Milestone 6 - Wildlife (Phase 6)
- [x] Rabbits & ducks preview (M1), now converted to the new system
- [x] `Animal` + `Species` data table: wander, graze, flee, seek food, eat, follow, stay, sleep (visible or hidden), fly, carry, perch
- [x] Species: deer (stag, does, fawn), red fox (x2, one a thief with a den), songbird flocks (sparrow, robin, blue tit), cats (Pudding, Ginger), stray dog Scruff, frogs, tawny owl, white stag (rare, dawn)
- [x] Time of day: nocturnal foxes/frogs/owl, diurnal birds, sleeping cats/dogs/deer with "z z"
- [x] Trust: hand-feeding (needs some trust), ground feeding (step back), befriending (tags along), adopting strays (follow / stay, catch-up teleport)
- [x] Reactions: prey flee from predators (and Biscuit), shy animals avoid villagers, dogs/foxes investigate prey
- [x] Carrots (regrowing farm patch) and bread (restocked daily); villager gift reactions; "adopt" gossip
- [x] Journal Wildlife page (field guide 9 species, friends, pets); 8 new secrets (47 total)
- Later: squirrels, visible lake fish, drinking

## ✅ Milestone 7 - Exploration (Phase 7)
- [x] Discoveries, secrets, notes, mystery seeds, hidden cave (M1-M2)
- [x] `Collectible` + `DiscoveryManager.COLLECTIONS`: 6 flowers (one night-only, one floating, one in the cave), 6 postcards (stories), 5 strange stones (glow at night, brighter after the beacon)
- [x] `WildFinds`: 6 of 8 procedural mini-scenes per playthrough at random clear spots (tree-collision checked)
- [x] New terrain pads + footpaths: Fairy Ring (loses you an hour at night), R.'s Lookout (telescope), Scorched Clearing
- [x] Story notes at the cabin, farmhouse and barn; new Visitor hints
- [x] Mystery chapter 2: beacon + 5 stones + telescope at night -> beam over the landing site -> the pod and R.'s letter
- [x] Journal Collection tab; 7 new secrets (54 total)

## ✅ Milestone 8 - Progression & Properties (Phase 8)
- [x] `SaveGame`: one JSON slot; clock (replayed so villagers catch up), secrets, places, collections, Progress, player, villager affinity/memory/relationships/news, animal trust and pets, exploration + wild-finds seed, beacon, door locks, every loose item (moved / eaten / spawned / changed kind)
- [x] Title screen Continue / New Game; autosave on sleep, title and quit; pause menu Save
- [x] `Progress`: coins, 16-slot bag (Q / I), skills (fishing, cooking, foraging, animals) with perks, homes, furniture storage, hats and jackets
- [x] Mabel's shop at the counter (honour system when she's out): food, furniture, clothes, the corner house; selling from the bag
- [x] `Homes`: claim the cabin (R.'s letter), buy the corner house (door, sign, deed update, gossip); ghost-preview furniture placement and pack-up
- [x] 4 new secrets (58 total); reward hats for Pressed for Time and Return Address
- Later: Hattie's stall, multiple save slots, villagers' exact positions in saves

## ✅ Milestone 9 - Expansion (Phase 9)
- [x] Terrain grew east (`east_extent`) and became a set of `valleys` (mountains = distance outside them); new pads, the sea as a 70 m round bay, the Eastern Pass road + cove lanes
- [x] Brindle Cove (`BrindleCove` builder): 5 buildings, furniture, lighthouse with sweeping beam (tilts up after the beacon), jetty, bobbing boats, benches, lamps, bus shelter, discovery zones
- [x] 3 villagers (Ada, Nell, Wendell) with schedules, homes, work POIs, new "cove" area and generated waypoints along the new roads; Fernhollow events skip far-away villagers
- [x] `RegionStreamer`: location groups sleep (hidden + process disabled) beyond 230 m, wake within 190 m
- [x] Fishing: 13 species (lake/sea, night-only rarities, kg ranges), fish log, Glimmerfin; Nell's fish counter pays 1.5x
- [x] Pastimes: Route 0 bus (after you've walked to the cove), bicycle (Mabel, 60 coins), flat-stone skipping, bedroll (Nell)
- [x] Seaview Cottage for sale; generic home buying; 9 new secrets (67 total); everything new is saved
- Later: more regions, boat, more recipes

## ✅ Milestone 10 - Polish (Phase 10)
- [x] Animated CC0 character: Quaternius Casual_Male / Casual_Female (`CharacterModel`), body choice in the bag (plus "Classic"), anim state machine, `HeadTurn` skeleton modifier, hats/backpack on bind-pose anchors, skin/shirt recolouring
- [x] `Music` autoload: generative music (pluck, bell, pad, bass; 6 moods; play/rest sessions; hushes for Lantern Night)
- [x] Audio buses Music / Effects; rain and sea-wave loops; weather-aware ambience
- [x] `Weather` autoload + `WeatherView` (rain particles, rain sound, wet ground) + DayNightCycle integration (cloud cover, grey skies, fog density, dimmer sun)
- [x] Weather reactions: villagers prefer indoors, birds shelter, frogs come out, faster bites; saved
- [x] Settings: master/music/effects volume, UI scale, tap-to-run, key rebinding (saved), readable checkboxes
- [x] Head look-at (player -> aimed object, villagers -> player/chat partner) and breathing
- [x] `--bench` performance tool: 270-400 fps, worst frame <= 8.3 ms; streaming halves draw calls in the cove
- [x] 2 new secrets (69 total)
- Later: seasons

## ✅ Milestone 11 - Story, Identity & Progression
- [x] `Story` autoload + `data/story/story.json`: chapters, favours, jobs, projects, town-spirit stages; goal strings (`place:`, `talk:`, `give:npc:item:n`, `secret:`, `flag:`, `stage:`, `favours:`, `projects:`, `species:`, `catch:`)
- [x] Intro letter on a new game; R. sent you the deed to Hollow Farm (ties the old mystery to the new premise)
- [x] 6 chapters: Off the Last Bus, Managed Decline, Lights over Lookout Hill, Signs of Life, Return Address, When the Radio Sings
- [x] Town spirit: Fading / Stirring / Waking / Thriving / Home (big title on each stage)
- [x] 10 favours (multi-step, some across both towns), daily odd jobs (3 a day, seeded by day)
- [x] Town Board UI (notices, odd jobs, projects); 6 projects with world changes (`RevivalWorld`)
- [x] Hollow Farm home, repairs + bed, 6 farm beds (plant / grow overnight / harvest), your market stall (sells overnight at 1.5x)
- [x] HUD objective tracker, pause-menu Story tab, "!" markers, the finale choice (stay / go) with different epilogues
- [x] Saved and restored; `--storytest`, `--projects`

## ✅ Milestone 12 - People, Not Templates
- [x] `DialogueBank` + `data/dialogue/*.json`: conditional lines (time, weather, friendship tiers, memory, story, events, activity, area), specificity weighting, anti-repetition memory (saved)
- [x] Per-villager greetings, moods, tiered "about me" (opens up with friendship), news, call-outs, asks, farewells
- [x] Opinions about every other resident (authored, falling back to relationship-based lines)
- [x] Story-aware villager-to-villager chats, including pair-specific ones
- [x] Dialogue options: favours offered / progress, "What do you make of ...?"

## ✅ Milestone 13 - One Cast, One Style
- [x] Villagers on `CharacterModel` (same Quaternius rig as the player); recoloured skin/shirt/trousers/hair; hats, caps, buns, beards on the model's head; props in hand bones
- [x] Animations: idle, walk, sit, cheer (gifts, festivals), flinch (hit, soaked); animation sleeps when far away
- [x] Optional per-villager bodies from the same pack (`assets/models/characters/`, profile `model` wish list) - see docs/ASSETS.md

## ✅ Milestone 14 - Light & Atmosphere
- [x] `DayNightCycle` rewritten around sun elevation: NIGHT / TWILIGHT / GOLDEN / DAY palettes (AM and PM variants) for sky, sun, ambient colour + energy, fog colour, saturation, glow
- [x] ACES tone mapping, colour ambient (cool shadows), SSAO tuned, soft directional shadows (angular distance + soft filter), moon shadows, glow threshold by day/night
- [x] Aerial perspective, sun scatter at golden hour, dawn valley mist (height fog)
- [x] Shader globals in project.godot (sky colours, sun dir/colour, daylight, wind) shared by all shaders
- [x] Sky: sun-side twilight band + belt of Venus, low-sun halo, lit clouds with glowing edges, milky way, tinted stars
- [x] Water: refraction (screen texture), Fresnel sky reflection, sun/moon glints with sparkle, wind-scaled waves, night-dimmed body colour
- [x] Grass gusts + tip highlight + backlight; new `foliage.gdshader` for trees/bushes (height-weighted sway, flutter, backlight)
- [x] `ForestAtmosphere`: light shafts (one MultiMesh, faded by distance, angle and sun height) + daytime pollen motes in the woods
- [x] `--bench` 249-316 fps (was 250-370 before M14; unchanged within noise). `--nohud`, `--noshafts` dev flags

## ✅ Milestone 15 - Work & Play
- [x] Crops data-driven (`story.json` "crops"): carrot 1 night x3, pumpkin 2 nights x2; seed packets (Mabel); 12 beds max
- [x] `Progress.RECIPES` + farmhouse stove (`KitchenUI`): carrot soup, apple crumble, fish supper, pumpkin pie
- [x] Stall: capacity (8/20), price locked at stocking, daily demand item at 2x (seeded by day)
- [x] Upgrades (`story.json` "upgrades", Town Board "Your Business" tab): kitchen, stall_sign, stall_big, sprinklers, more_beds, parcel_bag
- [x] Post rounds: parcel rack by the post office, named parcels, only the addressee accepts; cove pays more
- [x] Harvest Fair (TownEvents "fair", every 7th day): judging table, entry scored vs local rivals at 4 PM, Prize Boater hat
- [x] Gated new odd jobs (`requires` on jobs), new dialogue lines, 4 secrets (73)
- Not done: seasons, random roadside encounters (kept for M16)

## ✅ Milestone 16 - A Wider World
- [x] Seasons (`TimeManager.season()`, 7 days each): `season_leaf` / `season_grass` / `season_frost` shader globals blended in `DayNightCycle`; new `terrain.gdshader`; evergreen pines (`deciduous = false`); seasonal weather bias; crop `best_season`; winter growth +1 night; seasonal fair names; season-change titles; dialogue conditions spring/summer/autumn/winter
- [x] `FernhollowExtras` (built before nature): the Reading Room → Museum project (exhibits from collections, fish register, plaques, Juniper's paintings, donation box income in `Story.museum`, set-complete bonus)
- [x] New resident Theodora "Teddy" Vale (curator, inactive until the museum opens) + `teddy.json` + favour *Project Lantern* (Signal Hut → logbook → Juniper → Teddy → exhibit)
- [x] Hidden places on new terrain pads + trails: the Signal Hut (VDC Post 7) and Beryl's Garden (+ Gerald's favour *Beryl's Garden*)
- [x] `Story.talk_line` advances every quest waiting on the same villager; post rounds skip inactive villagers
- [x] 2 secrets (75); dev flags `--day=N`, `--collectall`

## ✅ Milestone 17 - The End
- [x] Goal + progress line (Story.goal_lines) on the Town Board and pause menu
- [x] Epilogue (scripts/story/epilogue.gd, data/story/epilogue.json) after the finale choice
- [x] The End screen, stats, credits, Keep playing / Title screen; save slot marked Completed (flag the_end)
- [x] Town Board 'Everything' tab: 100% checklist (Story.completion)

## Done since M16
- [x] Snow in winter, three save slots, Rowan Ashby and the bakery (first resident to move in as the town grows)
- [x] Silas Penhallow, the rowboat, and Gull Rock (Agnes's workshop) - the town's second newcomer, at Thriving

## Next ideas
- [x] Fishing from the boat, deep-water fish
- [x] A newcomer at Home: Dot Mercer and Route 0
- [x] Quaternius animals (deer, stag, fox, dog, farm animals) and vehicles (bike, bus, boat)
- Still code-built: rabbit, duck, songbird, cat, frog, owl (no matching CC0 models found)
- [x] Cutscenes: arrival, project reveals, chapter endings, Dot's return, Route 0's first run, fair results
- [x] Red squirrels (10th field-guide species); jumping fish in the lake and bay
- [x] Winter: Whispering Lake freezes (skating, ice fishing, ducks away); Bait Worms from Nell
- Ideas: breakable crates, villagers drinking at the well, villagers skating in winter, lures
