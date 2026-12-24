//! the cyborg's fangs: a winch, its cable screams off the drum, bites and hauls him in

const machine = @import("engine:audio/made/machine.zig");

pub const sounds = machine.sounds("cyborg_fangs", &.{
    .{
        .seconds = &.{ 0.19019, 0.22616, 0.26894 },
        .line =
        \\swing db -6 = motor 330>740@100>494@180 8 .7 lp 5200 .8 dr .5 a 20 h 100 d 110
        \\ + noise bp 1200>3800@100 1.3 a 40 h 30 d 110 v .5
        ,
    },
    .{
        .seconds = &.{ 0.21247, 0.25266, 0.30047 },
        .line =
        \\throw db -5 = motor 494>1319@150 8 .8 lp 8000 .8 dr .8 a 6 h 140 d 110
        \\ + noise bp 2200>5200@140 1.4 a 15 h 90 d 100 v .5
        ,
    },
    .{
        .seconds = &.{ 0.16834, 0.21559, 0.26984 },
        .line =
        \\bite db 0 = steel [780|660|555] 16 .9 [200|260|330]
        \\ + saw [330|277|233]>[660|554|466]@60 1 0 hp 700 .8 fl .3>1.4@140 .82 d [150|190|240]
        \\ + noise lp 5000>1200@45 .9 dr 1.7 d 110
        \\ + noise hp 2000 .7 d 12
        ,
    },
    .{
        .seconds = &.{ 0.23391, 0.27784, 0.3305 },
        .line =
        \\bite! db 3 = noise hp 1500 .7 dr 1 d 22
        \\ + motor 392>98@130 4 1 dr 1.8 h 20 d 280
        \\ + noise lp 7000>900@100 .85 dr 2.1 d 230
        \\ + noise disp 180 -.8 d 200 v .7
        ,
    },
    .{
        .seconds = &.{ 0.18591, 0.18591, 0.18759 },
        .line =
        \\stick db -1 = noise disp 120 -.78 d 140
        \\ + modes [380|320|270] 1:1:60 2.8:.8:36
        \\ + motor 294>587@120 8 .7 lp 4200 .8 at 40 h 90 d 70 v .6
        \\ + noise hp 2000 .7 d 12
        ,
    },
    .{
        .seconds = &.{ 0.26794, 0.26734, 0.26725 },
        .line =
        \\pull db -2 = motor [131|110|92]>[392|330|277]@200 8 .9 pk 1600 3 dr 1.2 h 190 d 80
        \\ + saw [196|165|139]>[294|247|208]@200 1 0 hp 900 .8 fl .6>.25@200 .8 h 180 d 80 v .5
        ,
    },
    .{
        .seconds = &.{ 0.12828, 0.14334, 0.18431 },
        .line =
        \\hook db -1 = noise disp 140 -.78 d 150
        \\ + motor 494>196@80 5 1 dr 1.2 d 160
        \\ + noise lp 4500>1000@50 .9 dr 1.6 d 130
        ,
    },
    .{
        .seconds = &.{ 0.28672, 0.335, 0.40547 },
        .line =
        \\tear db 1 = motor 220>1047@110 8 1 dr 1.4 h 100 d 20
        \\ + noise bp 4200>700@170 1.1 dr 1.9 at 105 d 260
        \\ + noise disp 200 -.82 at 105 d 220
        \\ + tri 160>55@60 dr 1 at 105 d 190
        ,
    },
    .{
        .seconds = &.{ 0.33759, 0.40147, 0.47741 },
        .line =
        \\spin db -5 = motor 262>659@290 8 .8 lp 5600 .8 am 12>29@290 .5 dr .6 a 15 h 280 d 110
        ,
    },
    .{
        .line =
        \\hold spin until stop,throw loop 900 db -10 = motor 659 8 .8 lp 5600 .8 am 28.9 .5 dr .6
        ,
    },
    .{
        .seconds = &.{ 0.13556, 0.16303, 0.19387 },
        .line =
        \\turn db -6 = motor 440>784@70>523@150 8 .7 lp 5600 .8 a 25 h 40 d 100
        ,
    },
    .{
        .seconds = &.{ 0.151, 0.17881, 0.21353 },
        .line =
        \\stop db -3 = motor 659>165@150 8 1 lp 4800 .8 dr 1 d 190
        \\ + modes 300 1:1:70 2.8:.7:40 at 110
        \\ + noise hp 2300 .7 at 110 d 10
        ,
    },
    .{
        .seconds = &.{ 0.1595, 0.20563, 0.26338, 0.16237, 0.211, 0.26763 },
        .line =
        \\hit1 db 0 = steel [300|252|212] 14 .88 [180|230|290]
        \\ + saw [392|330|277]>[784|659|554]@50 1 0 hp 500 .8 fl .25>1.8@150 .85 dr 1
        \\    d [170|215|270]
        \\ + noise lp 5000>1100@45 .9 dr 1.6 d 110
        \\ + tri 175>62@45 dr .9 d 140
        \\ + noise hp 2000 .7 d 12
        ,
    },
    .{
        .seconds = &.{ 0.25097, 0.25097, 0.25094, 0.2495, 0.24944, 0.24944 },
        .line =
        \\hit2 db 0 = motor [262|220|185]>[784|659|554]@80 8 1 dr 1.4 h 76 d 20
        \\ + noise lp 5500>1000@60 .9 dr 1.8 at 80 d 170
        \\ + tri 170>58@50 dr 1 at 80 d 170
        ,
    },
    .{
        .seconds = &.{ 0.27763, 0.27663, 0.27656, 0.27766, 0.27719, 0.27719 },
        .line =
        \\hit3 db 1 = saw [220|185|156] 1 0 hp 500 .8 fl .5>3@220 .82 dr 1.2 d 280
        \\ + noise lp 6500>900@90 .9 dr 1.9 d 200
        \\ + tri 165>54@60 dr 1.1 d 200
        ,
    },
    .{
        .seconds = &.{ 0.29519, 0.30325, 0.31144, 0.30388, 0.30372, 0.3115 },
        .line =
        \\hit4 db 1 = motor [740|622|523]>[104|87|73]@220 4 1 dr 1.9 d 320
        \\ + noise lp 6500>700@130 .85 dr 2.1 d 260
        \\ + noise disp 200 -.82 d 220 v .7
        \\ + tri 155>48@75 dr 1.2 h 10 d 240
        ,
    },
    .{ .seconds = &.{ 0.65656, 0.68506, 0.75544 }, .line = "hit! db 3 = @last! st 2" },
    .{
        .seconds = &.{ 0.29537, 0.35128, 0.41772 },
        .line =
        \\last db 1 = motor 523>82@220 4 1 dr 2 h 15 d 340
        \\ + noise lp 7000>600@170 .85 dr 2.2 d 310
        \\ + tri 160>46@80 dr 1.2 h 15 d 260
        ,
    },
    .{
        .seconds = &.{ 0.69956, 0.77941, 0.82237 },
        .line =
        \\last! db 4 room .6 .17 3000 = motor 165>1319@130 8 1 dr 1.4 h 126 d 10 v .7
        \\ + noise hp 1200 .7 dr 1.2 at 130 d 30
        \\ + motor 659>55@360 4 1 dr 2.2 at 130 h 40 d 500
        \\ + noise lp 8500>560@270 .8 dr 2.6 at 130 h 25 d 480
        \\ + tri 190>40@100 dr 1.4 at 130 h 50 d 400 v 1.2
        \\ + noise disp 300 -.85 at 130 d 320 v .6
        ,
    },
    .{
        .seconds = &.{ 0.10462, 0.12444, 0.14797 },
        .line =
        \\mark db -5 tuned = modes 1047 1:1:60 2.8:.6:30
        \\ + motor 523 8 .5 lp 4000 .8 h 40 d 90 v .6
        ,
    },
    .{
        .seconds = &.{ 0.35225, 0.41887, 0.49812 },
        .line =
        \\drag db -6 = motor 165 8 1 pk 900 3 rough 20 .5 dr 1.2 h 260 d 160
        \\ + noise bp 900 1 rough 26 .8 dr 1 h 260 d 160 v .6
        ,
    },
    .{
        .seconds = &.{ 0.30356, 0.37662, 0.42928 },
        .line =
        \\fall! db 1 = noise lp 5500>650@140 .85 dr 2 d 280
        \\ + motor 330>73@200 4 1 dr 1.5 d 280 v .7
        \\ + shards 180>14@350 900 4600 24 at 30 d 380 v .6
        ,
    },
    .{
        .seconds = &.{ 0.1095, 0.12994, 0.15403 },
        .line =
        \\land db -8 = tri 140>60@45 dr .6 d 130
        \\ + noise lp 1600 .8 d 60 v .7
        ,
    },
    .{ .seconds = &.{ 0.04944, 0.05878, 0.06991 }, .line = "step db -14 = noise lp 1200 .8 d 60" },
});
