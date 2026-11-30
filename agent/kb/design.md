# game design decisions

Decisions by the user (dated), with the agent's notes and challenges. Keep this current:
add new decisions, mark changed ones, and challenge suggestions that cost more than they
give (the user asked for that, 2026-11-28).

## hard rules

- no polytheistic content at all (the user, 2026-11-30, hard requirement): no gods,
  pantheons, idols, worship, shrines, rites or offerings, also not for machines or
  nature; check every story, name, dialogue line, enemy and place against it.
- no angels either (the user, 2026-11-30); demons are allowed.

## identity

- 2d top down action adventure, snes zelda like base, genre mixup (old world tech ruins in
  a pastoral land: wrecked cars, vending machines, power poles, a crashed satellite dish),
  not strict fantasy (2026-11-28).
- combat to come: weapons inspired by dark souls, soulslikes and zeldalikes, with a massive
  haul of weapons, animation, particles and sounds in extremely advanced detail
  (2026-11-28, see challenges).

- first weapon (2026-11-29): a rusty sword built end to end (frames, smears, sparks,
  sounds) against a training dummy (wobbles, sheds straw, no ai); with stamina (swings and
  rolls cost it), roll i-frames, and hit stop + screen shake kept subtle ("dont
  exaggerate"). lock-on and enemies come later.

- first enemy (2026-11-29): rogue robots from the old world ruins, a few near the wrecks in
  the west; souls-light: patrol, spot, a clear telegraph (eye glows, servo whine) before a
  lunge, a full heart per hit, 4 sword hits, stagger when hit, respawn when the player
  leaves the area; 0 hearts keeps the respawn at the start.

## art production (the user, 2026-11-30)

- the game is meant as a released title; the agent's sprites (player worst), animation
  depth and its own ideas are far below that bar. method change: characters and creatures
  are made 3d -> pixel in blender (modelled, rigged, mocap / keyed, rendered at sprite
  size with the palette ramps, normals and outline, then hand cleanup); blender is a
  tooling dependency only. the player stays 16x32. a creative direction round comes first
  (agent/kb/directions.md), art follows the chosen direction.
- "proceed all" (the user, 2026-11-30) took the agent's recommendations: direction C (the
  signal) with A's late summer mood, python only for blender (`agent/blender/`).
- agent choices on the way (the user may change them): blender poses, zig rasterizes (no
  gpu renderer in debian's blender); the drawn heads per facing pasted on 3d bodies (3d
  faces at 10 px read as masks); the new player frames replace the old ones (old ones in
  git, cbad0ed and before) because they move in every facing and the up / down rolls of the
  old set did not read.
- the rogue robot as direction C's first machine animal (agent's design, 2026-11-30): a
  grazer, an old lawn bot gone wild: blue beetle shell (its scrap stays blue), moss on the
  back, rust, four jointed legs, a lamp eye that shows its mood (warm, hot before a lunge,
  dark when stunned or wrecked), a feeler; behaviour unchanged.
- the werewolf in 3d (agent, 2026-11-30): the same colors and parts as the approved design
  (red fur shaded purple, purple mane, brown snout and torn trousers, sand eyes, pale
  claws), the head hung forward so the snout shows from the front, a tail; the change now
  starts from the new player (standing, hunching) and grows the wolf in (75, 90, 100 %).

## look

- the user's own pixel style and 15 color palette; every pixel stays on the palette
  (palette lock lighting only, freeblend removed as ugly, 2026-11-28).
- old school presentation: whole number scale, bars outside 4:3..21:9, 160-180 rows.
- light: day/night (6 min per day), sun shadows from standing sprites, clouds, wind; dithered
  light bands at night; lights shine from their ground point and height (a lantern lights
  the ground at the feet); warm lantern light as a dithered reddish yellow blend, only while
  the lantern is held.
- grass, flowers and similar lie flat on the ground: never in front of the player.
- no painted ground shadows in sprites: the engine throws them.
- player: traveler with a red hooded cape, boots, satchel strap.

- weather (2026-11-29): rain, thunderstorms, fog and windy spells, random per in game day
  (most days clear, a spell of 2-6 game hours fading in and out, fog in the mornings);
  look and sound only for now (gameplay effects may come with combat). rain and storms
  keep the sky one ramp step darker, fog is dithered haze in the haze color, thick toward
  the view's edges.

## sound

- no music, ever (2026-11-28). chip style sound effects synthesized in code, 16 bit
  samples (8 bit sounded flat), semi realistic ambience: birds by day, crickets at night,
  wind gusts, water. immersion and detail in sound matter (2026-11-29): cicadas in waves on
  summer days, not constant (the japanese anime summer feel).

## play

- sword on F or J (agent's pick, 2026-11-29): wind up 5, blade out 6, recover 10 ticks,
  committed; hits the dummy once a swing, cuts bushes, breaks pots. stamina 100: swing 20,
  roll 25, back after 40 ticks at 1.2 a tick; an empty bar starts nothing (a huff). roll
  i-frames ticks 3-19 of 27. a hit holds the world 3 ticks and shakes the view 1 px for 6.
- move, run, roll; E interacts (talk, read, open, pick up, lift and throw), Q switches the
  held key item, I opens the bag (E eats there).
- health 3 hearts in halves; hazards hurt with knockback and a short blink; 0 hearts
  respawns at the start; apples and soda heal, the well heals fully.
- inventory: key items in a bitset + the held one, consumables in a small stacking bag.

## challenges and open questions (agent)

- weapons at 16x32: soulslike combat lives on readable telegraphs (wind ups, recovery
  frames, i frames). at 16x32 a big weapon swing needs effect sprites larger than the body
  (32x32 or 48x48 overlays per swing) and clear smear frames; plan the sprite budget for
  that instead of drawing weapons into the 16x32 body frames.
- soulslike systems pull in stamina, poise, i frames on rolls, lock on, enemy ai with
  attack patterns and hit stop; each is a design decision. suggest: one weapon (a sword or
  a pipe, fitting the ruins) done end to end first (frames, smears, sparks, sounds, enemy
  reaction), then widen the haul; "massive" before one feels right risks a lot of
  rework.
- extreme detail at this resolution: detail comes from animation (frame count, smears,
  anticipation, impact frames, particles, screen shake, hit stop) more than from pixels
  per frame; suggest spending the detail budget there.
- visual core (the user, 2026-11-29): art and animation are the core of the game; much
  time and detail go into them, on a complete agent framework for sprite generation,
  detailed work, and verification and grading before anything ships.
- art overhaul (agent, 2026-11-29, the user away and asked the agent to decide): swing in
  5 phases with hand drawn poses and crescent smears, a visor dome robot, a burlap dummy,
  the stamina gauge built from the user's own unused capsule pieces (sheet 0,25), props
  redrawn in 3/4; the up/down tumbles stay the user's frames (see open.md).
- the art pipeline decides quality: the agent's own art read as amateur next to the user's.
  see `playbooks/art-pipeline.md` for the options; the choice is the user's.

## combat, weapons, werewolf, ambience (the user, 2026-11-29)

- the single swing is not enough: a full modern soulslike combat overhaul, inspired by
  soulslike games (specific references welcome); the agent may bring 3d animation (mocap
  and the like) into the 2d game through tooling, and should keep improving its tools.
- attacks, all of them: light combo chain on F, heavy / charged attack (hold), attacks out
  of a roll and a sprint, timed parry with a riposte.
- weapons, one per class: the rusty sword, a big sword (greatsword), a light saber
  (energy blade), and spells that can combo too.
- juice: rich but readable (per material hit sounds, sparks / oil / debris, impact
  frames, hit stop scaled by attack, light shake, death bursts).
- werewolf mode: a key morphs the player into a werewolf (morph animation), a timer runs
  down, a forced transform back at 0, then a slow recharge; a gauge like the stamina bar
  in brown-red-purple. the werewolf uses the player's colors inverted in weight: the
  player is mainly brown with some red/purple, the werewolf mainly red/purple with some
  brown.
- ambience is too thin, repetitive and has no sense of place: denser layered beds with
  variation (never an audible loop), sound that changes by area (forest, pond, plateau,
  ruins), time and weather. more sound depth only if it fits the pixel style; "still not
  modern sound": assess where the sound stands against modern pixel games first.
- ambience (the user took the agent's four recommendations, 2026-11-30): live noise beds
  in the mixer (never loop), pitch and gain wander on every ambient one shot and bird
  songs strung from syllables, places from a comptime zone field (forest, water, cliff,
  relic) driving the beds and a room echo per place, 32 khz (snes rate) and 16 voices.
  assessment behind it: the clear day was ~75-85% silence (one shots only, no bed), every
  repeat bit identical, mono and narrow, one room everywhere, 7 khz everywhere
- a hit cancels a swing (kept); the user's up/down roll tumbles get redrawn as tuck balls;
  the old cottage is deleted; effect shadows: make them better, not gone.

## combat core (the user, 2026-11-29)

- heavy: hold the light key (j / f) to charge, decided at the end of the light wind up so a
  tap has no lag (let go early: the light slash; then a heavy; long: charged); r / k is a
  heavy at once. parry on c / l. both hands always work.
- moves are a comptime table (`src/game/combat.zig`); a weapon swaps the table.
- placeholders first: every move shows the rusty sword swing until the user has felt the
  timing in play, then real frames through the art framework.
- agent choices (the user may change them): 10 tick press buffer; light chain of 3, the
  third a finisher, then it starts over; a roll or parry cuts only late recovery; a missed
  parry recovers in full, a clean one ends at once so the riposte can follow; a parried
  robot stands open 60 ticks; a riposte is invulnerable, free, and takes all its hp.

## weapons and spells (the user, 2026-11-29)

- all weapons from the start: rusty sword, greatsword, light saber; v / n cycles them
  while free (own weapon slot, the lantern stays on q).
- spells on their own key (g / h) with any weapon; mana fills by landing blade hits.
- the light saber is an old-world relic: quick, more damage to robots, it glows (a light
  at the player, the overlay glowing at night).
- agent choices (the user may change them): spells chain bolt, bolt, nova; the spell key
  after a finisher (light3, heavy, charged) is the nova at once; the light key in a spell's
  window weaves back to the blade; mana starts full (100), bolt 20, nova 40, 10 per robot
  hp a blade takes (the dummy counts 1); the greatsword is armored while its blade comes
  (a hit costs hearts, not the swing); saber +1 robot hp per hit.

## juice (agent choices on the user's direction "rich but readable", 2026-11-29)

- hit stop and shake grow with the hp a hit takes (3 ticks + 1 per hp more, shake 6 + 2);
  a robot going down holds 3 ticks more.
- impact frames: 2 ticks of the whole frame in ink and snow (split by brightness) on hits
  of 3+ hp, a robot going down and a parry; `fx impact off` switches them off (also for
  photosensitive players, a settings toggle once there is a menu).
- robots bleed oil drops on every hit, burst into blue scrap and oil going down (with a
  scrap rattle after the power down).
- sounds per weapon: swings (rusty, great lower and slower, saber a buzzing hum), robot
  hits (clank, heavy clank, sizzle); spells: bolt zap, bolt fizz pop where it lands, nova
  whomp; parry a ringing clang a fifth over; the nova shows a growing ring.

## werewolf mode (the user, 2026-11-29)

- t / u changes into the werewolf and back; 40 s of wolf time, empty to full in 120 s;
  the wolf fights with its own move set (claw chain swipe swipe maul, pounce on heavy and
  charge, a quick cheap dash, the spell key howls); its sprites drawn now (not
  placeholders), 32x32 (2x2 tiles) on the player's feet. the user approved the first key
  pose (front idle) as the base.
- agent choices (the user may change them): a change needs a quarter of the gauge, takes
  40 ticks in / 30 out and is untouchable; no parry, weapon swap or mana spells as a wolf;
  the howl staggers robots within 56 px and costs 5 s; quicker on foot (1.4 / 2.4 px per
  tick, dash 3.2); claws rake robots (no saber bonus); colors: red fur shaded purple and
  wine, pink highlights, purple mane, brown snout and the player's torn brown trousers,
  sand eyes that glow at night; the gauge a brown capsule with a red fill shaded purple.
