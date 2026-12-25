//! the cyborg's iron: an induction coil, its field hovers the core, throws it, snaps it back

const machine = @import("engine:audio/made/machine.zig");

pub const sounds = machine.sounds("cyborg_iron", &.{
    .{
        .seconds = &.{ 0.19819, 0.20291, 0.24234 },
        .line =
        \\shot db 0 = fm [165|131|104]>[494|392|311]@120 1.41 5>2@160 .7 dr .6 h 70 d 150
        \\ + noise disp 170 -.8 d 190
        \\ + sq 100 .5 lp 1400 1 h 40 d 120 v .7
        \\ + 3+ saw 82 5 24 lp 2600 1.3 dr .8 d 260 v .7
        ,
    },
    .{
        .seconds = &.{ 0.29916, 0.35547, 0.42316 },
        .line =
        \\shot! db 3 = noise disp 320 -.85 d 330
        \\ + fm 131>659@170 1.41 7>2@220 .8 dr 1 h 130 d 240
        \\ + noise lp 7000>900@140 .9 dr 1.6 d 260
        \\ + sq 100 .5 lp 1100 1.2 dr .6 h 60 d 300 v .9
        ,
    },
    .{
        .line =
        \\hold shot until hit loop 660 db -13 bend 0>5 = fm 247 1.41 2.4 .5 rm 100
        \\ + saw 196 3 14 ph 1500 1 6 .6 lp 3000 1 v .7
        ,
    },
    .{
        .seconds = &.{ 0.23834, 0.2925, 0.37197, 0.23834, 0.29016, 0.36256 },
        .line =
        \\hit1 db 1 = arc [1300|1000|800] 9500 100 h 40 d [200|260|340]
        \\ + modes [620|520|430] 1:1:260 1.52:.8:180 2.9:.7:110 4.6:.4:50
        \\ + noise hp 1700 .7 dr 1 d 20
        \\ + sq [110|92|78]>[60|52|45]@80 .5 lp 1300 1.2 dr .8 d 200 v .8
        ,
    },
    .{
        .seconds = &.{ 0.29469, 0.35044, 0.41675, 0.29466, 0.35041, 0.41672 },
        .line =
        \\hit2 db 2 = arc 1000 9500 50 h 100 d 260
        \\ + modes 390 1:1:380 1.52:.9:260 2.9:.7:150
        \\ + noise lp 6000>900@110 .9 dr 1.6 d 200
        \\ + sq 82>45@110 .5 lp 1200 1.2 dr 1 d 280
        ,
    },
    .{
        .seconds = &.{ 0.16853, 0.20041, 0.23809 },
        .line =
        \\land db -5 = modes 300 1:1:140 1.52:.7:90
        \\ + noise lp 1500 .8 d 70
        \\ + arc 3000 9500 30 d 200 v .4
        ,
    },
    .{
        .seconds = &.{ 0.24016, 0.29037, 0.34556 },
        .line =
        \\home db -2 = fm 196>784@120 1.41 2.4 .5 swell a 120 d 20
        \\ + modes 900 1:1:120 1.52:.8:80 at 120
        \\ + sq 100 .5 lp 1500 1 at 120 h 60 d 120 v .7
        \\ + arc 2600 9500 100 at 120 d 120 v .5
        ,
    },
    .{
        .seconds = &.{ 0.35066, 0.417, 0.49591 },
        .line =
        \\load1 db -3 = sq 100>200@300 .5 lp 700>3200@300 1.4 dr .8 a 20 h 280 d 120
        \\ + fm 392>1175@300 1.41 1.6 .3 swell a 300 d 80 v .8
        ,
    },
    .{
        .seconds = &.{ 0.34516, 0.40037, 0.48794 },
        .line =
        \\set db 1 = noise disp 300 -.85 d 300
        \\ + sq 100 .5 lp 900 1.3 dr 1 h 80 d 340
        \\ + arc 900 9500 100 h 100 d 300 v .8
        ,
    },
    .{
        .seconds = &.{ 0.26972, 0.32075, 0.38144 },
        .line =
        \\skid db -5 = arc 1800 8000 60 h 180 d 160
        \\ + noise bp 1100 1 rough 36 .6 h 160 d 160 v .6
        ,
    },
    .{
        .seconds = &.{ 0.32797, 0.39003, 0.46381 },
        .line =
        \\spark db -7 = arc 3000 9500 34 h 200 d 200
        ,
    },
    .{
        .line =
        \\hold spark until run loop 1000 db -13 = arc 2800 9500 22 rough 7 .7
        \\ + sq 100 .5 lp 700 1 v .3
        ,
    },
    .{
        .seconds = &.{ 0.34953, 0.41341, 0.49262 },
        .line =
        \\run db -4 = fm 196>1568@300 1.41 3 .6 swell a 300 h 20 d 100
        \\ + arc 2200 9500 60>200@300 a 20 h 280 d 100 v .7
        ,
    },
    .{
        .line =
        \\hold run until hit,burst loop 440 db -9 gl .6>1.4 bend -5>10 = fm 392 1.41 3.4 .6 dr .5
        \\ + arc 2200 9500 100 v .6
        ,
    },
    .{
        .seconds = &.{ 0.91378, 0.94184, 1.12066 },
        .line =
        \\burst! db 5 room .8 .2 4200 = arc 500 9500 50 h 320 d 640 v 1.2
        \\ + noise hp 1000 .7 dr 1.4 d 40
        \\ + sq 98>49@400 .5 lp 1000>300@600 1.3 dr 1.6 h 120 d 640 v 1.1
        \\ + noise disp 400 -.87 d 420
        \\ + modes 247 1:1:900 1.52:.9:640 2.9:.7:360 v .7
        ,
    },
    .{
        .seconds = &.{ 0.40909, 0.48225, 0.57897 },
        .line =
        \\line db -1 = noise disp 200 -.82 d 220
        \\ + arc 1300 9500 100 d 140
        \\ + noise disp 220 -.82 at 95 d 220
        \\ + arc 1200 9500 90 at 95 d 150
        \\ + noise disp 240 -.83 at 190 d 240
        \\ + arc 1000 9500 80 at 190 h 40 d 260
        \\ + sq 98 .5 lp 900 1.2 dr 1 at 190 d 300
        ,
    },
    .{
        .seconds = &.{ 0.31203, 0.37106, 0.44128 },
        .line =
        \\forged db 1 = modes 440 1:1:420 1.52:.9:300 2.9:.7:170
        \\ + sq 100 .5 lp 1800 1.2 dr .7 h 140 d 160 v .8
        \\ + noise hp 1700 .7 d 14
        \\ + arc 2400 9500 100 h 60 d 160 v .5
        ,
    },
});
