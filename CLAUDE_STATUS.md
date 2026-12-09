# CLAUDE_STATUS

Short working notes for Claude between sessions. Details: docs/DEVLOG.md, flags: docs/DEVELOPER.md.
Tests to run after changes: `--selftest`, `--storytest`, `--bondtest`, `--croptest`, `--chatsave`, `--gardentest` (+ `--gardenwalk`), `--sittalk`, `--roadcheck`, `--icons`, `--floatcheck`, `--dogtest`, `--weathertest`, `--training --trainingtest`, `--givetest`, `--fairplay=40` (all with `-- --world ... --quit`).

## Done (latest first)
- 2026-12-09 (8): Lost Dog favour can't stall; rain at least every 5 days + first-winter snow. NO winter wait for the
  finale (user: speedruns allowed). Shore catches into the bag; body visible in cutscenes; new-game training (walk/jump/V);
  "Give from bag" in conversations.
- 2026-12-09 (7): playtest list: physics interpolation + per-frame camera, lighting fill, cat meow, Clover apple,
  talk to seated villagers, hints to bottom, beds/orchard off the road (+ tree-free pads), depot slope, pixel icons
  (no emojis), stove recipe cards, Chapter 3 via Wendell (cove now required). All tests + fairplay (ends day 10) pass.
- 2026-12-09 (6): footsteps far quieter/softer (user: 'so loud'), own Footsteps bus + slider, snow crunch; villagers relaxing
  at home resume it on load (chatsave checks it). Hattie mid-walk pause not reproduced. All tests + save load pass.
- 2026-12-08 (5): good friends visit your garden seats (farm waypoints added to the path graph); villagers mention
  your garden; mastery jackets for finishing Everything-tab lists (incl. new 'every crop grown' row). All tests + save load pass.
- 2026-12-08 (4): new produce in 7 odd jobs + seasonal bakery orders (`season:` requirement); gardens: outdoor
  furniture placeable across each home's garden (5 new pieces). All six tests + save load pass.
- 2026-12-08 (3): villagers mid-conversation resume it after loading; Hollow Farm Orchard upgrade (4 seasonal fruit
  trees, 3 fruits, Orchard Jam). All tests + save-file load check pass.
- 2026-12-08 (2): conversation camera picks a free shoulder / goes face to face when walled in; fair-win gossip bug
  fixed + new town-talk deeds (legend fish, stag, skill mastery, good friends); 3 new crops + 2 recipes, data-driven
  bed looks. All four tests pass.
- 2026-12-08 (1): Friendship bonds (Bonds class): milestone moments + keepsakes, birthdays, daily gift falloff,
  journal hearts/birthdays, 2 secrets (88 total). Settings: Display/Shadows first.

## Known issues / unverified
- User wants: no emojis anywhere (pixel art instead), nothing clipping (run --floatcheck), quiet repeated sounds.
- Not hand-playtested: bond moments, birthday note, gift refusals, face-to-face talk view, new crops' balance.
- Stall demand pool changed (adds 2 dishes), so demand for a given day differs from older saves (harmless).
- Older README To do items: saving mid-moment, small code-built animals, sound check.

## Next priorities (in order)
1. Audit other sounds by level (user is sensitive to loud repeated sounds).
2. Hand-playtest batches 1-5; then new P2 content (e.g. house interior customisation, seasonal festivals).
Never add a map/minimap (user preference).
