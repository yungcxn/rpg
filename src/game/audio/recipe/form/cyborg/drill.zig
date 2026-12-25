//! the cyborg's drill: a hammer on a motor chatters, digs, roars out of the ground

const machine = @import("engine:audio/made/machine.zig");

pub const sounds = machine.sounds("cyborg_drill", &.{
    .{
        .seconds = &.{ 0.355, 0.42212, 0.502 },
        .line =
        \\spin db -4 = motor 131>392@300 7 .9 lp 4600 .8 dr 1 a 15 h 290 d 120
        \\ + ticks 12>36@300 420 22 h 290 d 60 v .4
        ,
    },
    .{
        .line =
        \\hold spin until stop,swing,throw,dive loop 900 db -12 = motor 392 7 .9 lp 3800 .8 dr .8
        \\    am 33 .5
        ,
    },
    .{
        .seconds = &.{ 0.19147, 0.22772, 0.27234 },
        .line =
        \\swing db -6 = motor 220>440@90>247@200 7 .9 lp 3600 .8 dr 1 am 33 .8 a 25 h 80 d 140
        \\ + ticks 33 700 18 h 190 d 40 v .5
        ,
    },
    .{
        .seconds = &.{ 0.17459, 0.19009, 0.23306, 0.17481, 0.19231, 0.23813 },
        .line =
        \\hit1 db 0 = motor [440|370|311]>[262|220|185]@120 7 1 dr 1.8 am 44 .5 h 50 d [130|170|220]
        \\ + clock 2600>1000@140 bp 1100 1.1 dr 1.4 d 190
        \\ + modes 150 1:1:120
        \\ + noise hp 1900 .7 d 12
        ,
    },
    .{
        .seconds = &.{ 0.1645, 0.16506, 0.1645, 0.16397, 0.16472, 0.16428 },
        .line =
        \\hit2 db 0 = motor [311|262|220]>[587|494|415]@120 7 1 dr 1.8 h 118 d 50
        \\ + ticks 50>90@120 520 18 h 110 d 60 v .7
        \\ + modes 140 1:1:120
        \\ + noise lp 5000>1100@50 .9 dr 1.6 d 110
        ,
    },
    .{
        .seconds = &.{ 0.27487, 0.32556, 0.42084, 0.27522, 0.34156, 0.43403 },
        .line =
        \\hit3 db 1 = noise lp 5500>800@90 .9 dr 1.9 d 190
        \\ + steel [370|311|262] 20 .91 [320|420|520]
        \\ + motor 370>147@200 7 1 dr 2 d 280 v .8
        \\ + modes 118 1:1:170
        ,
    },
    .{
        .seconds = &.{ 0.32528, 0.38506, 0.45747, 0.32869, 0.39097, 0.465 },
        .line =
        \\hit4 db 1 = noise lp 5000>1200@35 .9 dr 1.7 d 60
        \\ + noise lp 5000>1200@35 .9 dr 1.7 at 45 d 60
        \\ + noise lp 5000>1200@35 .9 dr 1.7 at 90 d 60
        \\ + noise lp 6500>700@130 .85 dr 2.1 at 135 d 260
        \\ + motor 494 7 1 dr 1.6 h 130 d 160 v .6
        \\ + modes 108 1:1:190 at 135
        ,
    },
    .{
        .seconds = &.{ 0.18688, 0.18681, 0.18681, 0.16275, 0.16166, 0.16356 },
        .line =
        \\bite db -2 = motor [523|440|370]>[415|349|294]@110 7 1 dr 1.8 am 40 .6 h 80 d 90
        \\ + shards 260>60@140 700 4800 14 h 60 d 140 v .7
        \\ + modes 160 1:1:80
        ,
    },
    .{ .seconds = &.{ 0.44947, 0.47903, 0.51331 }, .line = "last db 1 = @last! st 5" },
    .{
        .seconds = &.{ 0.49072, 0.53969, 0.63134 },
        .line =
        \\last! db 4 room .5 .16 2200 = noise hp 1200 .7 dr 1 d 28
        \\ + noise lp 8000>520@280 .8 dr 2.6 h 30 d 520
        \\ + motor 740>82@360 7 1 dr 2.2 h 60 d 460 v .9
        \\ + modes 80 1:1:360 1.7:.8:200 v 1.2
        \\ + shards 300>10@600 500 4200 24 at 60 d 640 v .5
        ,
    },
    .{
        .seconds = &.{ 0.2035, 0.242, 0.28778 },
        .line =
        \\throw db -2 = motor 262>880@110 7 .9 dr 1.2 lp 6500 .8 a 6 h 100 d 140
        \\ + noise bp 700>2800@100 1 dr 1.2 a 10 h 60 d 150
        ,
    },
    .{
        .seconds = &.{ 0.20638, 0.24559, 0.29603 },
        .line =
        \\stop db -4 = motor 392>98@220 7 1 lp 3800 .8 dr .8 am 33>8@220 .5 d 250
        \\ + modes 260 1:1:60 2.3:.7:34 at 170
        ,
    },
    .{
        .seconds = &.{ 0.35003, 0.41625, 0.49503 },
        .line =
        \\whirl db -6 = motor 294>220@300 7 .7 lp 3400 .8 am 22>14@300 .7 a 15 h 280 d 130
        \\ + noise bp 1200>800@300 1.1 am 22>14@300 .9 h 280 d 130 v .5
        ,
    },
    .{
        .seconds = &.{ 0.11472, 0.13637, 0.16222 },
        .line =
        \\bump db 0 = modes 250 1:1:130 2.3:.8:74 4.1:.6:40
        \\ + noise lp 4600>900@60 .9 dr 1.7 d 140
        \\ + motor 440>262@100 7 .9 dr 1 d 130 v .5
        ,
    },
    .{
        .seconds = &.{ 0.26044, 0.30972, 0.36831 },
        .line =
        \\dive db 0 = noise bp 2400>380@260 1 dr 2.2 h 60 d 260
        \\ + motor 494>131@280 7 1 dr 2 h 120 d 180 v .8
        \\ + shards 240>40@300 350 2600 18 h 120 d 260 v .6
        \\ + modes 95 1:1:200
        ,
    },
    .{
        .line =
        \\hold below until burst loop 840 db -8 bend 0>6 = noise lp 460 1.2 dr 1.6 rough 19 .6
        \\ + motor 330 7 .6 lp 900 .9 am 19 .4 v .7
        ,
    },
    .{
        .seconds = &.{ 0.33081, 0.39344, 0.46784 },
        .line =
        \\below db -5 = noise lp 600 1.1 dr 1.6 rough 22 .6 h 200 d 200
        ,
    },
    .{
        .seconds = &.{ 0.41506, 0.49359, 0.587 },
        .line =
        \\burst db 2 = noise lp 7500>600@220 .85 dr 2.4 h 15 d 400
        \\ + motor 196>740@160 7 1 dr 1.8 h 130 d 140 v .7
        \\ + shards 340>14@460 400 3400 26 d 500 v .7
        \\ + modes 96 1:1:240 1.7:.7:140 v 1.1
        ,
    },
    .{
        .seconds = &.{ 0.72059, 0.75009, 0.86047 },
        .line =
        \\burst! db 5 room .7 .2 1900 = motor 131>880@200 7 1 dr 2.4 pk 1500 2 a 5 h 260 d 320
        \\ + ticks 60>22@300 420 30 h 280 d 160 v .6
        \\ + noise hp 1200 .7 dr 1 d 30
        \\ + noise lp 7000>600@180 .85 dr 2.4 d 320
        \\ + modes 72 1:1:480 1.7:.9:280 2.9:.6:150 v 1.2
        \\ + shards 380>10@760 500 4600 30 at 120 d 800 v .6
        ,
    },
    .{
        .seconds = &.{ 0.46566, 0.55225, 0.66216 },
        .line =
        \\ring db -4 = steel 330 20 .94 640
        \\ + noise bp 1800>4200@200 1.4 a 40 h 120 d 160 v .5
        ,
    },
    .{
        .seconds = &.{ 0.08478, 0.10094, 0.12012 },
        .line =
        \\land db -8 = modes 140 1:1:100 1.7:.6:60
        \\ + noise lp 1500 .8 d 70 v .8
        ,
    },
});
