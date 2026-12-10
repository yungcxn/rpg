reference sprite sheets for the rpg: study only, never copied into the game.
the agent reads them to measure color ramps, colors per sprite, outlines and shading.

layout: one folder per game, inside it the site's sections (playable-characters, enemies, bosses,
tilesets, maps, effects, miscellaneous, ...), each sheet named as on the site. kitframes is ours.
catalog.txt lists every sheet with size, colors, frames and the site's asset id, plus keyword
lists by theme (tilesets, ui, vampire, werewolf, cats, machines, effects) and what is missing.

source: The Spriters Resource, the complete page of each game, saved by Claude through the user's
own Firefox (foxmcp), original files as the site serves them. No fetch script: the site refuses
scripts (403), and on 2026-12-06 it cut off the browser after ~1,100 sheets, then again after
~380 in a slower second run (kirby-super-star), so fill the rest in small runs hours apart and
stop at the first 403 or network error. Folders still on the old partial
rips are named in catalog.txt under status.

fill 2026-12-10 (foxmcp, the user's Firefox; file name ref__game__section__sheet by an anchor click,
then moved into game/section/): now complete from the site: secret-of-mana, ogre-battle,
pocky-rocky (game 1), romancing-saga-3 (site slug saga3), seiken-densetsu-3 (site: Trials of Mana
JPN), super-ghouls-n-ghosts, super-mario-rpg, super-metroid, swat-kats, taz-mania, terranigma,
tiny-toon-adventures (the site has 1 sheet), zelda-link-to-the-past, zelda-links-awakening-dx,
zelda-minish-cap, zombies-ate-my-neighbors, and new folders mega-man-zero-1 to -4, mega-man-zx,
mega-man-zx-advent (mega-man-zero keeps the older stage sheets). The old partial rip files stay in
their folders (SheetN.gif and hand picked ones). catalog.txt is not regenerated for them.
how the fill works (hard won): the page's icon src (/media/asset_icons/N/ID.ext?updated=T) maps to
/media/assets/N/ID.ext?updated=T; keep the ?updated query; the raw extension is png or gif and the
icon does not tell which (try png, close the "Problem loading page" tabs it leaves, retry the
failed ids as gif). Never move a .part file (Firefox still writes it; the sorter skips them).
About 1,000 downloads in a run bring a Cloudflare check that lifts after ~10 minutes: 3 s apart.
terraria/ (15,134 png) and calamity/ (9,205 png) are study only like the rest:
- terraria/: every Content/Images xnb of the user's Steam copy, converted by node on the npm
  package xnb (pure js, reads the lzx compression), sorted by file name prefix (item, npc,
  projectile, tiles, armor, player, gore, buff, wall, background, ...); NPC_4 = eye of cthulhu.
- calamity/: all pngs of github.com/CalamityTeam/CalamityModPublic (branch 1.4.4) in the mod's
  own folders (Items, NPCs, Projectiles, Tiles, Buffs, ...).
- fight screenshots: not downloaded, the user takes them while playing.
