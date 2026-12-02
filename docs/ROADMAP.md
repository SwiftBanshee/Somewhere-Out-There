# Roadmap

Each milestone leaves the game playable. ✅ done · 🔶 partly started · ⬜ not started

**Rule: milestones are worked on in order (1, 2, 3, 4, ...).** Milestone 4 was built early;
Milestone 3 is now being finished before moving on to 5. Small pieces of later milestones
may appear early only when they fall out naturally from the current one.

**Next up: Milestone 6 - Wildlife.**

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

## 🔶 Milestone 6 - Wildlife (Phase 6) - NEXT
- [x] Rabbits & ducks preview
- Modular animal behaviour system, more species (deer, fox, birds, cats, dogs)
- Feeding, befriending, adopting

## 🔶 Milestone 7 - Exploration (Phase 7)
- [x] Discoveries, secrets, notes, mystery seeds
- Collectibles, procedural points of interest, more mysteries, hidden cave

## ⬜ Milestone 8 - Progression & Properties (Phase 8)
- Inventory, skills, cosmetics
- Claiming/buying properties (the cabin and the for-sale house are ready for this)
- Furniture placement
- Saving & loading (secrets, time, object positions)

## ⬜ Milestones 9-10 - Expansion & Polish
- More regions (world streaming), more settlements, vehicles, activities (fishing first)
- Real audio, animation, accessibility options, performance passes
