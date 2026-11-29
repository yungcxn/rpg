# pixel craft: animation, effects, props (researched 2026-11-29)

Distilled from a web research pass; sources inline. Saint11 tutorials are gif only (not
read). Marked (unverified) where no primary source was found.

## melee swing
- slynyrd pb56 (top down, 8 dirs): anticipation 1, smear frames, follow through 1 (full
  extension + 1 px into the target, no smear, held longer), recover 1; sword timing
  100/50/50/50/100/50 ms; no smear on anticipation or recover; sword smears are angular.
  https://www.slynyrd.com/blog/2025/5/23/pixelblog-56-top-down-character-attack-animation
- slynyrd pb9: one smear frame is often enough, color gradation inside it adds smoothness;
  stretch arm/weapon a little at max extent; hold follow through; overshoot 1 px for one
  frame after recovery; too much anticipation reads as input lag.
  https://slynyrd.com/blog/2018/9/8/pixelblog-9-melee-attacks
- alttp (zelda3 source, src/player.c): 9 sword steps per facing, sword a separate sprite,
  holds 2,1,1,1,1,4,1,1,2 ticks = 14; step 5 is the extended pose (held 4, hit fires);
  about 7 body poses for 9 sword positions. https://github.com/snesrev/zelda3
- slash shape (jasontomlee): one clean crescent, no stray pixels, head wide, tail narrow
  (narrow end = passage of time), the full shape lives 1-2 frames, follows the blade path.
  https://jasontomlee.itch.io/slashfx/devlog/629732/tutorial-2-slash-shape-fundamentals
- powerhoof: linger on extremes, rush in betweens; end pose of attack n is the
  anticipation of attack n+1. https://www.powerhoof.com/?p=850
- dissipation (unverified): erode from the tail over 2-3 frames, white core -> light -> mid.
- hit flash: alttp cycles enemy palettes every tick for 29 ticks, knockback 15 ticks.
  juice guides: white 2 ticks, hit stop 2-3 ticks for light weapons.

## enemies
- ds3 (gamedeveloper, jerry zhang): signal + attack >= 340 ms, hitbox active 2-4 frames,
  end pose >= 240 ms, return is the longest (punish window); the opening silhouette hints
  the attack. https://www.gamedeveloper.com/game-platforms/anatomy-of-an-enemy-attack-in-dark-souls-3
- slynyrd pb31: simple distinct shapes, neutral grey base + one accent color contrasting
  the stage, dark outline; explosions: circles thinning to rings, fast then slow, white
  hot -> warm -> grey smoke. https://www.slynyrd.com/blog/2020/12/14/pixelblog-31-shmup-sprite-design
- squash and stretch keep the area; stretch accelerating, squash stopping or landing.

## weather and particles
- rain (budgetpixel): 1 px streaks at 2:1, 4-6 px per frame; splash 4 frames: 2 px line ->
  4 px hollow ring 1 px high -> 2 dots outward -> gone; reflections shift rows +-1 px.
  https://budgetpixel.com/blog/how-to-animate-pixel-art-rain-and-reflections-in-4-frames
- leaves (slynyrd pb33): a 2x2 particle at 1 px per frame, cut the top half every other
  frame to fake a flip. https://slynyrd.com/blog/2021/7/16/pixelblog-33-wind-effects

## buildings, texture
- 3/4 view about 45 degrees, roof angles as seen front on, one light (slynyrd pb3).
- pokemon emerald (crosley): 16x32 player, 32 px storey, 16x32 door, roof 50-60 % of the
  house rows, houses 4x4 to 5x5 tiles. https://blakecrosley.com/blog/pixel-art-structures-on-iphone
- slynyrd pb45: wall tops brighter than sides; bricks divide 16 with 1 px grout; cracked
  variants. pb2: no orphans, few key clusters repeated at varied spacing, negative space,
  few colors. https://www.slynyrd.com/blog/2018/2/15/pixelblog-2-texture

## lines and linters
- lospec outlines: straight diagonals repeat one segment length (mix lengths differing by
  1); curves change segment length monotonically (5,2,2,1,1 good, 5,2,1,2,1 a lump); no
  outline where objects touch. https://lospec.com/articles/pixel-art-outlines
- linters seen: geefuoco/pixel-art-tutor pr 41 (jaggies, banding as aligned staircase
  ends, pillow as concentric rings), uilianks/pxl (mit). `px grade` has its own versions.
- rotation: rotsprite (scale2x x3, sample), cleanEdge (torcado, mit, shader). `px rot`.

## timing at 60 fps
- alttp swing 2 / 4 / 4 hold / 4 = 14 ticks; slynyrd sword ~6 / 9 / 6 / 3 = 24 ticks.
- walk and idle 4 frames at 0.2 s (slynyrd); run 6 frames, bob -1, -1, +2.
