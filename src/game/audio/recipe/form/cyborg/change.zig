//! the cyborg's change: the arm roars down out of the sky and bites on, back it flies home

const machine = @import("engine:audio/made/machine.zig");

// as judged on its page: every blow three semitones up, the same at every level
pub const sounds = machine.sounds("cyborg_change", &.{
    .{ .seconds = &.{0.78297}, .line =
    \\far st 3 size 0 db -11 room .8 .3 1800 = noise lp 900>240@300 1 dr 1.6 a 8 h 40 d 420
    \\ + modes 90 1:1:240 v .6
    },
    .{ .line =
    \\hold falls until land loop 460 db -5 = noise bp 1100 .8 dr 1.6 rough 21 .4
    \\ + noise hp 3400 .8 v .4
    \\ + saw 98 5 24 lp 800 1.1 dr .8 v .4
    },
    .{ .seconds = &.{0.86738}, .line =
    \\land! st 3 size 0 db 6 room .9 .2 2000 = noise hp 1100 .7 dr 1 d 34
    \\ + noise lp 9000>420@300 .8 dr 2.8 h 40 d 620
    \\ + modes 66 1:1:520 1.6:.9:320 2.7:.7:180 v 1.3
    \\ + steel 240 26 .94 900 v .7
    \\ + shards 240>10@700 300 3400 52 at 90 d 760 v .6
    \\ + noise lp 1500 .8 dr 1.3 rough 12 .7 at 120 h 100 d 460 v .5
    },
    .{ .seconds = &.{0.17981}, .line =
    \\bite1 st 3 size 0 db 0 = noise hp 1700 .7 d 14
    \\ + modes 300 1:1:110 2.2:.9:70 3.9:.7:40
    \\ + steel 380 18 .9 260 v .8
    \\ + modes 170 1:1:120 at 48
    },
    .{ .seconds = &.{0.242}, .line =
    \\bite2 st 3 size 0 db 1 = noise hp 1500 .7 d 16
    \\ + modes 235 1:1:140 2.2:.9:84 3.9:.7:48
    \\ + steel 300 20 .91 340 v .8
    \\ + modes 125 1:1:170 at 44 v 1.1
    \\ + noise hp 2400 .8 at 60 a 6 h 40 d 200 v .4
    },
    .{ .seconds = &.{0.22869}, .line =
    \\lift st 3 size 0 db -5 = motor 165>277@200 5 .8 lp 2800 .9 dr 1 a 25 h 170 d 80
    \\ + noise bp 900 1 rough 24 .7 a 20 h 160 d 100 v .7
    \\ + steel 180 14 .88 220 at 40 v .4
    },
    .{ .seconds = &.{0.21909}, .line =
    \\swing st 3 size 0 db -4 = noise bp 600>1500@110 1 dr 1.2 a 40 h 40 d 170
    \\ + modes 130 1:1:140 1.7:.7:80 at 120
    \\ + noise lp 1800 .9 at 120 d 120 v .7
    },
    .{ .seconds = &.{0.39063}, .line =
    \\lens st 3 size 0 db -9 = ticks 9 1500 5 h 330 d 20
    \\ + noise hp 3400 .7 d 8
    \\ + saw 196 3 12 lp 1400 1.2 dr .5 at 235 a 10 h 90 d 160 v .8
    \\ + modes 620 1:1:70 2.4:.7:40 at 235 v .7
    },
    .{ .seconds = &.{0.13131}, .line =
    \\lensoff st 3 size 0 db -13 = modes 480 1:1:60 2.4:.7:36
    \\ + saw 147 3 12 lp 900 1.2 dr .4 d 160 v .7
    },
    .{ .seconds = &.{0.16319}, .line = "unlock1 size 0 db -3 = @bite1 st 2" },
    .{ .seconds = &.{0.21169}, .line = "unlock2 size 0 db -2 = @bite2 st 2" },
    .{ .seconds = &.{0.58778}, .line =
    \\jet st 3 size 0 db 1 room .6 .15 2400 = noise hp 1500 .7 dr 1 d 24
    \\ + noise lp 1500>7000@120 .9 dr 2.2 a 8 h 120 d 360
    \\ + modes 88 1:1:260 1.6:.8:150 v 1.1
    \\ + noise lp 900 1 dr 1.6 rough 18 .7 h 160 d 380 v .7
    },
    .{ .line =
    \\hold jet until gone loop 520 db -5 = noise bp 1500 .8 dr 1.6 rough 26 .4
    \\ + noise lp 700 1 dr 1.3 v .6
    },
    .{ .seconds = &.{0.97947}, .line =
    \\gone st 3 size 0 db -14 room .9 .4 1500 = noise lp 800>260@400 1 dr 1.3 a 20 h 60 d 460
    },
    .{ .seconds = &.{0.59297}, .line =
    \\ash st 3 size 0 db -20 = shards 26 1800 5200 16 h 420 d 300
    },
});
