# Somewhere Out There - the long README (archive)

This is the full README as it stood on 2026-12-07, before it was cut down to a summary. Every milestone, feature write-up and screenshot is still here. The short version is the main [README](../README.md).

---

# Somewhere Out There

*A little countryside, a lot of maybe.*

**Somewhere Out There** is a cozy, open-world countryside life sim made with **Godot 4.7**.

**A struggling countryside town that you help rebuild, while making a life of your own and
uncovering its secrets.**

Six weeks ago a letter found you: the deed to an abandoned farm in a town called Fernhollow,
and four words - *THEY NEED SOMEONE. COME. - R.* Nobody has seen R. for a year. Fernhollow is
down to nine people, and the council has it on a list for "managed decline".

You get off the bus with one bag. What happens next is up to you: restore Hollow Farm, sell
your carrots on your own market stall, do favours for the neighbours, fund town projects that
change the place for good, fish, explore, befriend a fox... or follow the story up Lookout Hill,
where strange lights come down at night. The story gives you direction; it never takes the
wheel.

> **Status:** v1.0 - the story, the town's revival, people who feel like people, a new look, a business to run, and four seasons (Milestones 11-16).
> Playable, growing one milestone at a time. Every milestone leaves the game in a working state.

![Evening light over Whispering Lake](screenshots/m14_lake_evening.png)

| | |
|---|---|
| ![Mabel and the deed](screenshots/m12_talk_mabel.png) | ![Hollow Farm restored, with six farm beds](screenshots/m11_farm.png) |
| ![The town board: notices, odd jobs, projects](screenshots/m11_board.png) | ![The Story journal](screenshots/m11_journal.png) |
| ![Fernhollow's square at night, after the town has come back to life](screenshots/m11_square_night.png) | ![Dawn over Fernhollow](screenshots/m14_dawn.png) |
| ![Simple conversations](screenshots/talk_simple.png) | ![Messages bottom-left, achievements in their own card](screenshots/messages.png) |
| ![Snow in winter](screenshots/winter_snow.png) | ![The finale: the light comes down](screenshots/finale.png) |
| ![Rowan's bakery](screenshots/bakery.png) | ![Three save slots](screenshots/save_slots.png) |
| ![Rowing across the bay](screenshots/rowing.png) | ![Gull Rock](screenshots/gull_rock.png) |
| ![A proper jump](screenshots/jump.png) | ![Treading water](screenshots/swim_tread.png) |
| ![Breaststroke, head first](screenshots/swimming.png) | ![New outfits in the bag's Outfit tab](screenshots/outfits.png) |
| ![Silas the old sailor](screenshots/silas_pirate.png) | |
| ![Pedalling](screenshots/riding.png) | ![Conversations framed over your shoulder](screenshots/talk_framing.png) |
| ![Lantern Night in the square](screenshots/m5_festival.png) | ![Talking to Hattie](screenshots/m4_npc_talk.png) |
| ![Market Day](screenshots/m5_market.png) | ![Fast asleep](screenshots/m5_bed.png) |
| ![The hidden cave](screenshots/m2_cave_in.png) | ![Something in the barn](screenshots/m3_barn.png) |

---

## Table of contents

1. [What you can do right now](#what-you-can-do-right-now)
2. [How the game works](#how-the-game-works)
3. [Getting started](#getting-started)
3. [Controls](#controls)
4. [Roadmap: milestones in order](#roadmap-milestones-in-order)
5. [How the project is built](#how-the-project-is-built)
6. [Project structure](#project-structure)
7. [Art, audio and assets](#art-audio-and-assets)
8. [Developer tools and testing](#developer-tools-and-testing)
9. [Known issues](#known-issues)
10. [Credits and licence](#credits-and-licence)

---

## How the game works

**The loop.** Earn coins (odd jobs on the Town Board, favours, fishing, post rounds, selling crops and cooking
from your stall) → spend them on **town projects** (each one visibly changes Fernhollow) and on **upgrades** for
your farm and stall (which earn you more) → the town's spirit rises → new projects, people and story open up.

**A typical day.** Harvest your beds and collect your stall's takings in the morning, check the Town Board,
take a job or the post round, chat to people, cook or fish in the evening, stock the stall, sleep. Every
seventh day there's a fair.

**The story** gives direction, never orders: the current step is always in the top-right corner, with a **Tip**
under it naming one useful thing you could do right now (coins waiting at your stall, crops ready, a project
you can afford, someone who needs a hand...).
**Secrets** are little optional extras to stumble on - nothing in the ending depends on them.

**Saving:** three save slots on the title screen (Play). The game saves when you sleep, from the pause menu, and
when you quit.

**The goal:** bring Fernhollow back to life, and find out where R. went. It's written at the top of the Town
Board and the pause menu's Story tab, with how far along you are ("Fernhollow is Waking (the ending needs
Thriving) · Main story: 3 of 5 chapters done").

**The ending.** Chapter 6, *When the Radio Sings*, opens once you've lit the beacon on Lookout Hill
(chapter 3), got Fernhollow off the council's list (chapter 4) and the town is *Thriving*. The light comes down over the
stones and you choose: stay, or go with them for a while. Then an **epilogue** - slow shots of the valley saying
what became of the town, your farm and each villager (it depends on your friendships and what you built) - and
**The End**, with your stats and the credits. The save slot is marked *✓ Completed*; pick **Keep playing** to carry on
in that save, or go back to the title screen.

**100%:** the Town Board's *Everything* tab lists the rest (projects, upgrades, favours, friends, field guide,
fish, secrets). None of it is needed for the ending.
## What you can do right now

**Follow the story (or don't)**
- Six chapters: *Off the Last Bus*, *Managed Decline*, *Lights over Lookout Hill*, *Signs of Life*,
  *Return Address* and *When the Radio Sings*. They start by themselves when their time comes, and the
  current step is always shown in the top-right corner and in the pause menu's **Story** tab.
- The town's **spirit** grows from *Fading* to *Stirring*, *Waking*, *Thriving* and *Home* as you help.
  People notice: what they say, what they gossip about and what the town looks like all change.
- A finale with a real choice, and two different outcomes. The game carries on after either.

**Help Fernhollow come back to life**
- **Favours:** ten residents' personal problems (a gnome that walks, a lost boot, a catfish older than
  Gerald, forty undelivered love letters...). Villagers with something to ask have a **!** over their head.
- **Odd jobs:** three new paid jobs on the **Town Board** every morning.
- **Town projects:** fund them at the board and the world changes - repair Hollow Farm, bunting and
  string lights in the square, farm beds, your own market stall, the post office reopening, lamps
  along the cove's lanes.
- **Run a little business:** buy carrot and pumpkin seeds from Mabel, grow them in your farm beds, cook
  soups, crumbles, suppers and pies on your farmhouse stove, and sell it all from your own stall (it sells
  overnight; something different is in demand each day at double price). Upgrade your stall, beds and kitchen
  on the Town Board's **Your Business** tab.
- **New people move in:** once Fernhollow is *Waking*, Rowan Ashby opens a bakery in the empty shop by the square.
  His order board wants something different each day (carrots, apples, pumpkins) and pays double the shop price.
- **The bay:** once Fernhollow is *Thriving*, Nell's cousin Silas sails home and reopens the boatshed in Brindle Cove.
  Buy his rowboat (90 coins) and row out across the bay - there's a little island out there with a story on it.
- **Post rounds:** once the post office reopens, take a daily round of parcels and hand each one to the right person.
- **The Harvest Fair:** every seventh day, enter your best pumpkin or dish in the square. Beat Hattie's marrow.

**Live through the year**
- Four seasons of seven days each. Leaves turn gold and red in autumn; in winter it snows, and the snow
  settles on the valley and slowly melts. Spring is showery and summer is bright. Crops have their best seasons, and each season ends with its own fair.
- **The Fernhollow Museum:** reopen the old Reading Room and everything you collect goes on display.
  Visitors leave donations, and a new resident arrives to run it - with a secret of her own.
- **Hidden places with a story:** a council listening post on a lonely hill, and a forgotten garden in the woods.

**Get to know people who feel like people**
- Every resident has their own voice, history, opinions about everyone else and things they'll only
  tell you once you're friends.
- They talk differently in the rain, at night, at work, on festival days, after you've helped them -
  or thrown a crate at them - and as the story moves on. They try not to repeat themselves.
- They call out to you as you pass, ask for help, pass on gossip and chat with each other about the
  town (and about you).
- All villagers now share the player's animated art style, each with their own colours, hair and hats, and
  they talk with their hands.
- Talking is simple: **Chat** (E), one button when they need something from you, and **Goodbye** (Esc).
- Everyone has their own **voice**, a babble made with a different instrument for each: Gerald growls, Ada croaks,
  Mabel and Nell chirp, Hattie and Teddy are nasal reeds, Toby hums, Juniper warbles, Wendell whistles
  softly, Otis buzzes - each with their own pitch, pace and melody, in conversations and when they chat to each other around town. Volume: Settings -> Voices.
  Listen without playing: [docs/voices_preview.wav](voices_preview.wav).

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
- Named places to discover and **75 hidden secrets and easter eggs**, tracked in the Journal (Esc)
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
| Talk: Chat / leave | E or Space / Esc (or click) | – |
| Row your boat: get in / row / turn / step ashore | E / W S / A D / Space | X / left stick / A |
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

### ✅ Milestone 11 – Story, Identity & Progression
*Give the player a reason to be here.*
- [x] An opening that explains why you're in Fernhollow (R.'s letter and the deed to Hollow Farm)
- [x] Six-chapter main story, data-driven (`data/story/story.json`), tying the old mystery to the town's revival
- [x] Town spirit (Fading → Home) that changes dialogue, gossip and the world
- [x] Ten favours from residents, daily odd jobs, six town projects with visible results
- [x] Hollow Farm becomes yours: repair it, dig farm beds, grow carrots, sell them on your own stall
- [x] Story tab in the pause menu, objective tracker on screen, the Town Board window
- [x] A finale with a choice and two outcomes (stay, or go with them for a while)

![The square once it's been spruced up](screenshots/m11_square_day.png)

### ✅ Milestone 12 – People, Not Templates
*Make residents feel like actual people.*
- [x] Data-driven dialogue (`data/dialogue/<villager>.json`) with conditions: time, weather, friendship, memory, story, events, activity, place
- [x] Personal histories that open up as you become friends; opinions about every other resident
- [x] Villagers remember what they've said and avoid repeating themselves
- [x] They call out to you, ask for help (a **!** marker), react to the story and the town's mood
- [x] Story-aware villager-to-villager conversations (couples, rivals, old friends)

### ✅ Milestone 13 – One Cast, One Style
*Every character belongs in the same game.*
- [x] Villagers use the same rigged, animated Quaternius bodies as the player (idle, walk, sit, cheer, flinch)
- [x] Per-villager colours (skin, shirt, trousers, hair), hats, caps, buns and beards on the new heads; held props in their hands
- [x] Optional: drop more bodies from the same pack into `assets/models/characters/` and villagers pick them up automatically (see [Art, audio and assets](#art-audio-and-assets))

![Villagers in the new style](screenshots/m13_villagers.png)

### ✅ Milestone 14 – Light & Atmosphere
*A world that looks as good at 6 AM as it does at midnight.*
- [x] Lighting follows the sun's height, not the clock: night → twilight → golden hour → day, with pinker mornings and more orange evenings
- [x] Colour grading per time of day, cooler shadows, richer midday colour (ACES tone mapping), stronger ambient occlusion, soft-edged shadows, moonlit shadows at night
- [x] Atmosphere: distant hills take on the sky's colour, the sun glows through the haze, low valley mist at dawn
- [x] Sky: sunrise/sunset glow gathered around the sun, sun-lit clouds with glowing edges, a milky way, tinted stars, a softer moon halo
- [x] Water: see-through shallows that bend what's beneath, sky reflections, sparkling sun and moon glints, waves that grow in the wind
- [x] Wind: gusts roll across the meadows; trees and bushes now sway (trunks stay put) and glow when backlit
- [x] Forests: soft shafts of morning and evening sun under the trees, pollen drifting around you in the woods
- [x] Same performance as before (250-315 fps on the development PC)

![Before and after](screenshots/m14_before_after.png)

| | |
|---|---|
| ![Dawn over Fernhollow](screenshots/m14_dawn.png) | ![Evening at the lake](screenshots/m14_lake_evening.png) |
| ![Moonlit lake](screenshots/m14_night.png) | ![Morning in the woods](screenshots/m14_woods.png) |

### ✅ Milestone 15 – Work & Play
*Earning a living should be fun, not a grind.*
- [x] Two crops: carrots (one night) and pumpkins (two nights), grown from seed packets bought at Mabel's
- [x] Farmhouse kitchen with four recipes (carrot soup, apple crumble, fish supper, pumpkin pie): dishes sell for far more than their ingredients and make the best gifts
- [x] Your stall: limited shelf space, prices locked when you stock it, and a different item in demand every day at double price
- [x] Six business upgrades on the Town Board (kitchen, sign & awning, bigger stall, sprinklers, six more beds, postbag)
- [x] Post rounds: a daily set of parcels for named residents (the cove pays extra)
- [x] The Harvest Fair every seventh day: enter a pumpkin or a dish, judged at 4 PM against the locals; first prize unlocks the Prize Boater
- [x] New odd jobs that need your crops and cooking; residents talk about your farm, stall and the fair
- [x] 4 more secrets (73 total)

| | |
|---|---|
| ![Ripe carrots and pumpkins at Hollow Farm](screenshots/m15_farm.png) | ![The farmhouse stove](screenshots/m15_kitchen.png) |

### ✅ Milestone 16 – A Wider World
*Somewhere worth coming back to, all year round.*
- [x] Seasons: four 7-day seasons with seasonal leaves, grass and frost (blending over the last day), seasonal weather, crops with a best season, and a fair to close each one (Blossom, Midsummer, Harvest, Frost)
- [x] The Fernhollow Museum (town project): your flowers, postcards, strange stones and fish catches on display, daily visitor donations, a bonus when a display is complete, history plaques and Juniper's paintings
- [x] A new resident, **Theodora "Teddy" Vale**, the curator, and her storyline *Project Lantern*: why Fernhollow was really put on the council's list
- [x] The Signal Hut: a 1977 council listening post with a radio mast, a survey map and a logbook to return
- [x] Beryl's Garden: Gerald's late wife's walled garden, and his favour to find it
- [x] One conversation now settles every quest waiting on that person
- [x] 2 more secrets (75 total)

![The four seasons](screenshots/m16_seasons.png)

| | |
|---|---|
| ![Inside the museum](screenshots/m16_museum.png) | ![The Signal Hut](screenshots/m16_signal_hut.png) |
| ![Beryl's Garden](screenshots/m16_garden.png) | ![Autumn at Hollow Farm](screenshots/m16_autumn.png) |

### ✅ Milestone 17 – The End
*A story should finish.*
- [x] A clear goal from the start, with progress, on the Town Board and in the pause menu
- [x] After the finale's choice: an epilogue of 5-7 shots around the valley, words picked from what you did (friendships, projects, the lighthouse, stay or go) - text in `data/story/epilogue.json`
- [x] *The End*: your stats, rolling credits, then **Keep playing** or **Title screen**; the save slot says *✓ Completed*
- [x] The Town Board's *Everything* tab: a 100% checklist, never needed for the ending

| | |
|---|---|
| ![The morning after](screenshots/ending_morning.png) | ![What became of everyone](screenshots/ending_people.png) |
| ![The End](screenshots/the_end.png) | ![The Everything tab](screenshots/board_everything.png) |

**Since M17:** fish from your rowboat (F, with a rod in your bag, once you've stopped). Well out in the bay the water is deep, and two fish live only there: Bay Cod and Old Gnasher the Conger. One new secret.

![Fishing from the rowboat](screenshots/boat_fishing.png)

**One art style:** deer, the White Stag, foxes and dogs (Biscuit too), the bike, the barn bus and your rowboat now use Quaternius models, the same artist as the people. New at Hollow Farm: Clover the horse, three sheep and Mrs Trotter the pig, grazing south of the barn (give them a pat). Rabbits, ducks, songbirds, cats, frogs and the owl are still code-built (no matching models exist yet).

| | |
|---|---|
| ![Animal models](screenshots/animal_models.png) | ![Farm animals](screenshots/farm_animals.png) |
| ![The bike](screenshots/bike_model.png) | ![The rowboat](screenshots/boat_model.png) |
| ![The bus in the barn](screenshots/bus_model.png) | |

**A last newcomer:** when Fernhollow reaches *Home*, **Dot Mercer** - the Route 0 driver who brought you in on the last bus, and the 'D.' who left the note in the barn - moves into the old depot by the bus stop. Her favour, *Route 0 Runs Again*: find her bus, bring water for the radiator and a hot Fish Supper for the drive. After that the bus waits at the Fernhollow stop and Dot drives you to Brindle Cove for free.

| | |
|---|---|
| ![Dot Mercer](screenshots/dot.png) | ![Route 0 at the stop, and the depot](screenshots/route0_bus.png) |

**Arrival cutscene (new game):** R.'s letter, then Route 0 rattling up the valley road, pulling in at the stop, you stepping off and the bus turning for home. [Space] skips. Built on a small reusable `Cutscene` player (letterbox bars, captions, its own camera).

| | |
|---|---|
| ![R.'s letter](screenshots/intro_letter.png) | ![Route 0. Last stop: Fernhollow.](screenshots/intro_last_stop.png) |
| ![...and the road goes on](screenshots/intro_arrival.png) | |

**More cutscenes:** funding a town project now shows you what it changed: a slow camera arc round the new stall, the bunting in the square, the reopened post office, the museum, the farm beds or the lit lamps along the cove lanes, with the project's line as a caption. It waits until you've closed the Town Board. And Dot's first run out of Fernhollow gets a send-off: the doors fold shut and Route 0 pulls away up the road before you arrive at the cove. Both can be skipped with [Space].

| | |
|---|---|
| ![The square, after](screenshots/reveal_square.png) | ![The cove lanes, lit](screenshots/reveal_lighthouse.png) |
| ![Route 0's first run](screenshots/route0_first_ride.png) | ![Dot comes home](screenshots/dot_returns.png) |
| ![Chapter 1 complete: Hollow Farm](screenshots/chapter_arrival.png) | ![Chapter 4 complete: the whole town](screenshots/chapter_signs_of_life.png) |
| ![Chapter 3 complete: the stones at night](screenshots/chapter_lights.png) | ![Chapter 5 complete: the hill at dawn](screenshots/chapter_return_address.png) |

Finishing a chapter now plays a short scene too (the farm, the square, Lookout Hill, the whole town from above) with "Chapter N complete" and the chapter's closing line, in place of the old pop-up title. The finale keeps its own scene. When Fernhollow reaches *Home*, a look at the depot with its lights on announces Dot's return. All story moments wait in a queue until you're free (not in a menu or a conversation).

**Riding, properly:** on the bike your feet go round on the pedals and your hands hold the grips (the bike is now sized for you); on Clover you sit in the saddle, rock with her stride, hold the reins and lean in at a gallop; in the rowboat your hands hold the oars, which now have grips, the blades dip into the water on each pull and you lean with the stroke. Sheep and Mrs Trotter waddle instead of sliding, and hop when patted.

| | | |
|---|---|---|
| ![Bike](screenshots/riding_bike.png) | ![Horse](screenshots/riding_horse.png) | ![Rowing](screenshots/rowing.png) |

**Fair results, squirrels and jumping fish:** if you're in town at 4 PM on a fair day, the judging plays as a short scene at the fair table with your result. Red squirrels now live in four patches of woodland: they hop, flick their tails, take apples from your hand once they trust you, and are the field guide's tenth species. And fish jump in the lake and the bay near you, with a splash and a spreading ring, more often at dawn and dusk.

| | | |
|---|---|---|
| ![Fair results](screenshots/fair_results.png) | ![Red squirrel](screenshots/squirrel.png) | ![A fish jumps](screenshots/fish_leap.png) |

**Polish pass (your bug list):** pumpkins sit on the ground (their collision matched a round ball, not a squat pumpkin); Agnes's workshop on Gull Rock and the island's pines are rooted into the rock; villagers whose body already has a hat (Gerald, Dot, Silas, Mabel, Rowan) wear that one in their colours instead of a second hat floating on top; smoother shadows (higher resolution, blended cascades, no stripes on the faceted ground); a lower jump (about 1.1 m - Clover still clears fences); and **Clover is Hattie's**: pat her and read her tag, and Hattie asks you to offer her an apple - after that you can ride her whenever you like (older saves where you've already ridden her keep that).

| | | |
|---|---|---|
| ![Hats](screenshots/villager_hats.png) | ![Pumpkins](screenshots/pumpkins_grounded.png) | ![Gull Rock](screenshots/gull_rock.png) |
| ![Smooth shadows](screenshots/smooth_shadows.png) | ![Mushroom steps](screenshots/mushroom_steps.png) | ![Shadows setting](screenshots/settings_shadows.png) |

With the lower jump the giant mushrooms in the Mushroom Grove were out of reach, so each now has three little toadstool steps up its uphill side. A new **Shadows** option (Low / Medium / High) in Settings trades shadow smoothness for speed. A float audit of all 303 props also caught the Brindle Cove jetty, whose posts stopped short of the sea bed. And the Settings tick boxes now actually show a box (and a tick). A screenshot tour of every location caught two more: shop signs on low buildings were cut off by the roof (now just above the door), and rocks on steep mountainsides hung off the downhill edge (now seated on the lowest ground beneath them).

![The Salty Kipper's sign, readable](screenshots/salty_kipper_sign.png)

Conversations frame the person you're talking to properly now: the camera swings round over your shoulder and tilts so their face sits above the conversation box (even indoors, and even for long speeches), instead of your own head filling the view. Menu panels are also more solid, so the town behind doesn't show through the text.

![Talking to Mabel](screenshots/talk_framing.png)

Mabel, Teddy and Hattie look like themselves again (buns and hair, not the hats their body models came with), big place and chapter titles wait until you've finished a conversation or closed a menu, and the menus read properly ("1 coin", "Needs 2 carrots (you have 2)", "Your first day in the valley").

| | |
|---|---|
| ![Buns](screenshots/villager_buns.png) | ![The stove](screenshots/stove_wording.png) |

**Winter on Whispering Lake, and bait:** in winter the lake freezes over. Walk out onto the ice and you skate: slow to get going, slow to stop, leaning into the glide. With a rod in hand you chip a hole and fish straight through the ice. The ducks leave until spring. (One new secret.) Nell now sells **Bait Worms** at her fish counter: with a tin in your bag, each cast uses one for quicker bites, no old boots, and rare fish nearly twice as often.

| | |
|---|---|
| ![Whispering Lake, frozen](screenshots/frozen_lake.png) | ![Skating](screenshots/skating.png) |

**Sound levels:** every sound is measured when the game starts and the loud ones (thuds, knocks, barks, wooden steps, wind, waves) are turned down to a common level; the same sound can't stack up on itself; a limiter on the master channel stops anything clipping.
**Ride Clover:** Hattie's horse can be ridden once Hattie says so (see the polish pass above). E to climb on, Shift to gallop, Space to jump, E to get down. She won't go into deep water, grazes wherever you leave her, and wanders home to her meadow overnight. (One new secret.)

| | |
|---|---|
| ![Riding Clover](screenshots/riding_clover.png) | ![Off across the fields](screenshots/riding_clover_back.png) |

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

---

## Known issues

- A villager who was at home when you saved re-plans their evening on load, and two villagers chatting reload standing where they were rather than mid-conversation (everyone else, including Otis on his round, carries on where they were).
- Rabbits, ducks, songbirds, cats, frogs and the owl are still the original code-built shapes (no matching CC0 models yet).

*Fixed recently:* villagers carry on where they were when you load; they no longer shut doors in each other's faces, and meeting head-on in a doorway one says "after you"; Clover is saved (and saving while riding her works); the flower boxes now sit in a neat ring round the fountain; the hidden cave no longer lets daylight
through its walls; the well spits back anything that matters (keys, rods, quest things, furniture) and only keeps food
and junk; Clover stops at walls instead of walking her head through them.

| | |
|---|---|
| ![Flower boxes round the fountain](screenshots/square_flowers.png) | ![The cave, sealed](screenshots/cave_sealed.png) |
| ![Gerald waits in the doorway to let Mabel in](screenshots/doorway_pass.png) | |

---

## Credits and licence

- Made with [Godot Engine](https://godotengine.org) (MIT licence).
- Character, animal and vehicle models: Quaternius (CC0) - *Ultimate Animated Character Pack*, *Ultimate Animated Animal Pack*, *Farm Animal Pack*, *Public Transport Pack*, *Ships Pack*. See `assets/CREDITS.md`.
- Everything else (world art, sound, music, code, writing) was made for this project.
- **Licence:** not chosen yet. Until one is added, all rights are reserved by the project owner.
  (If you want others to be able to reuse the code, MIT is a common choice. Add a `LICENSE` file.)