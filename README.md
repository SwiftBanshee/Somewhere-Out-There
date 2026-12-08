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
| ![A red squirrel](docs/screenshots/squirrel.png) | ![A fish jumps](docs/screenshots/fish_leap.png) | ![Some of the villagers](docs/screenshots/villager_hats.png) |
| ![Toasting a marshmallow](docs/screenshots/roasting.png) | ![Bramble bush](docs/screenshots/brambles.png) | ![A snowman in the square](docs/screenshots/snowman.png) |
| ![Off the rope swing](docs/screenshots/rope_swing.png) | ![A kite over Lookout Hill](docs/screenshots/kite.png) | ![Autumn chanterelles](docs/screenshots/mushrooms.png) |
| ![First person, carrying the suitcase](docs/screenshots/first_person.png) | ![Your journal](docs/screenshots/journal.png) | ![The Town Board](docs/screenshots/town_board.png) |

## What's in the game

- **A story with an ending.** Six chapters, a choice at the finale (stay or go), an epilogue that reflects what you
  built and who you befriended, then *The End*. The one thing to do next is always in the top-right corner.
- **Bring a town back to life.** Fund projects on the Town Board (farm repairs, the square, a market stall, the post
  office, a museum, the cove lamps) and watch each one change the world, with a short cutscene. Town spirit grows
  from *Fading* to *Home*, and new people move in.
- **A life of your own.** Grow carrots and pumpkins, cook at your stove, sell from your stall, run the post round,
  enter the weekly fair, buy homes and furniture, and change your outfit.
- **14 characters with routines** (13 villagers, and a mysterious Visitor). They work, shop, chat, gossip about you, have favours to ask, and remember
  what you've done. Clover the horse is Hattie's (ask her first).
- **Out and about.** Ride a bike or a horse, take Route 0 to Brindle Cove, row to Gull Rock, fish in the lake
  and the sea (bait helps), skip stones, swim, and skate when the lake freezes.
- **Little things to do.** Toast marshmallows at the campfire (golden brown, or charcoal), pick wild berries in summer
  and autumn and bake a bramble pie, forage mushrooms in autumn, build snowmen in winter, take the rope swing into
  Whispering Lake, fly a kite from Lookout Hill, and play fetch with Scruff.
- **Wildlife and seasons.** Ten species in the field guide (deer, foxes, squirrels, an owl...), four seasons
  with snow in winter, day and night, rain and fog.
- **Secrets.** 82 optional ones to stumble on (clues on the Journal's *Hidden (???)* page, answers in `docs/SPOILERS.md`).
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

Every control can be changed in **Settings**, which also has volume sliders, text size, field of view and shadow quality.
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
- [ ] **Listen to the sound properly.** Sound levels were balanced by measurement only. Wind and rain were turned
      down and doors got new open/close sounds (8 Dec): check they sound right in game.
- [ ] **Check the lower jump everywhere.** It's about 1.1 m now; the mushrooms got steps, but there may be other
      spots that used to need a big jump.
- [ ] **Settings:** move the new *Shadows* option up so you don't have to scroll to find it.
- [ ] **Conversations against a wall:** the camera can still end up too close to you.
- [ ] **Small animals** (rabbits, ducks, songbirds, cats, frogs, the owl) are still simple code-built shapes.
      They need matching free (CC0) models in the same style.
- [ ] **Saving mid-moment:** villagers at home re-plan their evening on load, and a chatting pair reloads standing
      rather than mid-conversation.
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
