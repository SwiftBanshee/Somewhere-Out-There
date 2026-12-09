# Somewhere Out There

*A little countryside, a lot of maybe.*

A cozy open-world life sim made with **Godot 4.7**. A letter from someone called R. gives you an abandoned farm in
**Fernhollow**, a valley town the council has written off. Step off the last bus, rebuild the farm and the town,
make friends, and follow the strange lights over Lookout Hill to find out where R. went.

> **Status:** complete and playable from the arrival cutscene to *The End* (and you can keep playing after).
> Now in polish: fixing what looks or feels off before adding anything new.

![Fernhollow at sunset](docs/screenshots/hero_town.png)

| | | |
|---|---|---|
| ![Arriving on Route 0](docs/screenshots/intro_last_stop.png) | ![Talking to Mabel](docs/screenshots/talk_framing.png) | ![Riding Clover](docs/screenshots/riding_horse.png) |
| ![Rowing the bay](docs/screenshots/rowing.png) | ![The cove lamps lit](docs/screenshots/reveal_lighthouse.png) | ![A chapter ends](docs/screenshots/chapter_signs_of_life.png) |
| ![Winter on the lake](docs/screenshots/frozen_lake.png) | ![Skating](docs/screenshots/skating.png) | ![The fair results](docs/screenshots/fair_results.png) |
| ![A red squirrel](docs/screenshots/squirrel.png) | ![Your garden at dusk](docs/screenshots/garden.png) | ![Some of the villagers](docs/screenshots/villager_hats.png) |
| ![Toasting a marshmallow](docs/screenshots/roasting.png) | ![Five crops at Hollow Farm](docs/screenshots/farm_crops.png) | ![A snowman in the square](docs/screenshots/snowman.png) |
| ![Off the rope swing](docs/screenshots/rope_swing.png) | ![A kite over Lookout Hill](docs/screenshots/kite.png) | ![The orchard in summer](docs/screenshots/orchard.png) |
| ![First person, carrying the suitcase](docs/screenshots/first_person.png) | ![Friends and birthdays in your journal](docs/screenshots/journal_people.png) | ![The Town Board](docs/screenshots/town_board.png) |

## What's in the game

- **A story with an ending.** Six chapters, a choice at the finale (stay or go), an epilogue that reflects what you
  built and who you befriended, then *The End*. The one thing to do next is always in the top-right corner.
- **Bring a town back to life.** Fund projects on the Town Board (farm repairs, the square, a market stall, the post
  office, a museum, the cove lamps) and watch each one change the world, with a short cutscene. Town spirit grows
  from *Fading* to *Home*, and new people move in.
- **A life of your own.** Grow carrots, potatoes, strawberries, winter leeks and pumpkins, plant an orchard (apple, cherry, pear, plum), cook at your stove, sell from your stall, run the post round,
  enter the weekly fair, buy homes and furniture, lay out a garden (lamps, picnic table, tent, fences...), and change your outfit.
- **14 characters with routines** (13 villagers, and a mysterious Visitor). They work, shop, chat, gossip about you, have favours to ask, and remember
  what you've done. Become friends and they'll mark it with a keepsake (furniture, then a jacket of their own); learn their
  birthdays and bring a present on the day. Good friends drop by to sit in your garden. Clover the horse is Hattie's (ask her first).
- **Out and about.** Ride a bike or a horse, take Route 0 to Brindle Cove, row to Gull Rock, fish in the lake
  and the sea (bait helps), skip stones, swim, and skate when the lake freezes.
- **Little things to do.** Toast marshmallows at the campfire (golden brown, or charcoal), pick wild berries in summer
  and autumn and bake a bramble pie, forage mushrooms in autumn, build snowmen in winter, take the rope swing into
  Whispering Lake, fly a kite from Lookout Hill, and play fetch with Scruff.
- **Wildlife and seasons.** Ten species in the field guide (deer, foxes, squirrels, an owl...), four seasons
  with snow in winter, day and night, rain and fog.
- **Long-term goals.** Finish a list on the Board's *Everything* tab (field guide, fish, friends, crops) for a mastery jacket.
- **Secrets.** 88 optional ones to stumble on (clues on the Journal's *Hidden (???)* page, answers in `docs/SPOILERS.md`).
- **Saves.** Three slots; it saves when you sleep, from the pause menu and when you quit.

## Play it

1. Install [Godot 4.7](https://godotengine.org/download) (standard version, not .NET). No plugins needed.
2. In Godot, click **Import** and pick `project.godot` in this folder.
3. Press **F5**. (The first import takes a moment.)

## Controls

| Do | Keyboard / mouse | Gamepad |
|---|---|---|
| Move / look / jump / run | WASD / mouse / Space / hold Shift | Sticks / A / L3 |
| First person / third person (first person is the default) | V or scroll wheel | R3 |
| Interact: talk, use, pick up, sit, ride | E | X |
| Throw / place carefully | Hold left mouse / hold right mouse | RB / LB |
| Use what you're holding (cast a rod, pour) | F | Y |
| Put in bag / open bag | Q / I or Tab | B / D-pad down |
| Fast-forward time | Hold T | Back |
| Menu, journal, settings, save | Esc | Start |

Every control can be changed in **Settings**, which also has volume sliders (including one just for footsteps), text size, field of view and shadow quality.
The full list is in the pause menu's **Controls** tab.

## To do

Things that still need to happen, roughly in order:

**Fixed after the 7-8 Dec playtests:** slower story pace (ending about day 11 at the earliest); the intro bus drives
straight off up the road; 60 FPS on Windows (Vulkan); no rain or fog until day 5; first person view (the default);
held things sit in your hands; paper notes lie flat instead of floating; an old bed in the farmhouse before it's
repaired, plus a nudge to sleep at 10 PM (sleeping makes you "well rested": a little faster until evening); a short
quest card (chapter + one next step); the journal is a notebook with an Achievements page and a *Hidden (???)* page
for achievement hunters; the Town Board is a cork board with pinned notices; the bag is a grid of pockets.

- [ ] **Play it start to finish by hand** and note anything that feels off. Check how the new pace feels; that loading
      an old save keeps everything (saves past the old targets may drop a town stage); winter villagers stay off
      the frozen lake. Mabel's apple job can still be done with apples bought from Mabel (it pays; it just no longer
      grinds town spirit).
- [ ] **Try first person everywhere:** on the horse, the bike, in the rowboat, fishing, skating and in cutscene
      hand-offs. In third person, walking backwards while carrying plays the forward walk.
- [ ] **Keep auditing** (ongoing): wildlife edge cases, physics objects, NPC routines over many days, UI flows.
- [ ] **Footsteps (9 Dec):** made much quieter and softer (plus a snow crunch in winter) with their own volume slider; check by ear.
- [ ] **Listen to the sound properly.** Sound levels were balanced by measurement only. Wind and rain were turned
      down and doors got new open/close sounds (8 Dec): check they sound right in game.
- [ ] **Check the lower jump everywhere.** It's about 1.1 m now; the mushrooms got steps, but there may be other
      spots that used to need a big jump.
- [ ] **Garden (8 Dec):** garden pieces (Mabel's shop, GARDEN) go anywhere round your homes (Hollow Farm has the most room);
      check placing on slopes and that nothing ends up blocking a path villagers use.
- [ ] **Garden visits + mastery (8 Dec):** good friends (2+ hearts) visit your outdoor seats between 10 AM and 6 PM, one a day;
      check it feels natural.
- [ ] **Farm layout (9 Dec):** the beds were on the farm road; they're now in a cleared field south of the road by the barn, and the orchard is north of the road. Check both by eye.
- [ ] **Smoother movement (9 Dec):** physics interpolation is on and the camera updates every frame (it used to step at 60 Hz). Check walking, riding, rowing and doors (no sliding after a teleport).
- [ ] **Item pictures + stove (9 Dec):** every item has a hand-made 16x16 pixel icon (bag and stove); the stove is now recipe cards. Check they read well.
- [ ] **Story (9 Dec):** Chapter 3 now sends you to Wendell at the Brindle Cove lighthouse, so the cove is part of the main story.
- [ ] **Weather (9 Dec):** never more than 5 days without rain (after the first 4 dry days), and snow on the first day of winter.
- [ ] **First minute (9 Dec):** a new game starts in third person (the intro shows you), then three small lessons: walk, jump, V for first person. Check it feels quick.
- [ ] **Fishing (9 Dec):** shore catches go straight into the bag now (like the boat); a full bag puts them at your feet.
- [ ] **Give from bag (9 Dec):** in a conversation, "Give from bag" lists only what they'd take (with its picture). Check it with parcels and favour items.
- [ ] **Lost Dog (9 Dec):** after you take Otis's favour, Biscuit goes missing the next day and stays lost until you bring him home.
- [ ] **Orchard (8 Dec):** buy it on the Town Board (Your Business); check the fruit rhythm.
- [ ] **New crops (8 Dec):** check strawberries / potatoes / leeks feel worth planting, and the beds read clearly from a distance.
- [ ] **Conversations near walls (8 Dec):** when there's no room over your shoulder the view switches to face to face; check it in tight rooms.
- [ ] **Friendships (new, 8 Dec):** play through to Friends / Good friends with a few villagers and check the keepsake moment,
      the birthday note at 8 AM and the gift limit (two presents a day count, then they politely refuse) feel right.
- [ ] **Small animals** (rabbits, ducks, songbirds, cats, frogs, the owl) are still simple code-built shapes.
      They need matching free (CC0) models in the same style.
- [ ] **Saving mid-moment:** villagers relaxing at home re-plan their evening on load (chatting pairs now carry on talking).
- [ ] **Hattie:** decide whether she keeps the hard hat her model came with (she's bare-headed now).
- [ ] **Mountainside rocks:** check close-up that none still hover on very steep slopes.
- [ ] **Speed on other PCs:** only tested on this one (190-260 FPS); try a slower machine with Low shadows.
- [ ] **Choose a licence** (none yet, so all rights are reserved). MIT is a common choice for code.
- [ ] **Gamepad in menus**: the bag, shop, Town Board, stove and Settings don't set a starting button for a controller.
- [ ] **A gentler first ten minutes** that teaches the loop (earn coins, fund a project, watch the town change).
- [ ] **Later ideas** (only after the above): a photo mode, thunderstorms and windy days, something special for your closest friendships, villagers skating in winter, fishing lures, breakable crates, villagers
      drinking at the well, a cow for the farm (needs the real cow model, not the costume one).

## More

- [docs/DEVELOPER.md](docs/DEVELOPER.md): how the project is built, where things live, and every test and screenshot flag.
- [docs/ROADMAP.md](docs/ROADMAP.md): the milestones (all done) and ideas.
- [docs/DEVLOG.md](docs/DEVLOG.md): what changed, change by change.
- [docs/HISTORY.md](docs/HISTORY.md): the old long README, with every feature write-up and screenshot.
- [docs/SPOILERS.md](docs/SPOILERS.md): how to find every secret.
- [docs/ASSETS.md](docs/ASSETS.md): art direction and the optional model downloads.

## Credits

Made with [Godot Engine](https://godotengine.org) (MIT). Character, animal and vehicle models by Quaternius (CC0):
*Ultimate Animated Character Pack*, *Ultimate Animated Animal Pack*, *Farm Animal Pack*, *Public Transport Pack*,
*Ships Pack* (see `assets/CREDITS.md`). Everything else (the world, sound, music, code and writing) was made for
this project.
