//! the cyborg's pipe: furnace glass, it roars, stretches, sets with a tick and breaks

const machine = @import("engine:audio/made/machine.zig");

pub const sounds = machine.sounds("cyborg_pipe", &.{
    .{
        .seconds = &.{ 0.26131, 0.31078, 0.36956 },
        .line =
        \\breath db -6 = noise bp 2600>900@240 1.4 swell a 200 h 30 d 70
        \\ + noise lp 700 .9 dr .8 a 60 h 180 d 80 v .6
        ,
    },
    .{
        .seconds = &.{ 0.42137, 0.42137, 0.42137 },
        .line =
        \\blow db -3 = noise lp 900>3200@260 1.1 dr 1.6 a 25 h 240 d 160
        \\ + modes [330|277|233] 1:1:300 2.76:.5:160 a 60 h 200 d 120 v .5
        \\ + saw 73>98@260 3 16 lp 900 1.3 dr .6 a 40 h 220 d 120 v .6
        ,
    },
    .{
        .line =
        \\hold blow until hotburst,sets,breath,out loop 1080 db -14 bend 0>5 = noise lp 1900 1.1
        \\    dr 1.2 rough 9 .5
        \\ + fm 330 2.76 .6 .1 am 5 .4 v .4
        ,
    },
    .{
        .seconds = &.{ 0.16175, 0.19278, 0.22925 },
        .line =
        \\lash db -4 = noise bp 700>4200@70>1400@180 1.2 dr 1.2 a 25 h 40 d 130
        \\ + fm 294>587@80 2.76 1.2 .2 a 25 h 50 d 120 v .5
        ,
    },
    .{
        .seconds = &.{ 0.31703, 0.38038, 0.43959, 0.37434, 0.41987, 0.48078 },
        .line =
        \\splash1 db -1 = noise lp 5500>900@80 1.2 dr 1.8 d [160|200|250]
        \\ + noise hp 2800 .8 rough 70 .7 at 20 a 10 h [90|140|200] d 260 v .6
        \\ + modes [180|152|128] 1:1:100 v .9
        \\ + 3+ shards 120>14@260 2400 8200 40 at 60 d 300 v .5
        ,
    },
    .{
        .seconds = &.{ 0.235, 0.232, 0.23294 },
        .line =
        \\sets db -5 tuned = shards 160>20@200 3000 9000 60 d 260
        \\ + modes [2093|1760|1480] 1:1:240 2.76:.5:120 v .7
        ,
    },
    .{
        .seconds = &.{ 0.217, 0.2155, 0.21516 },
        .line =
        \\crack db -2 = shards 400>60@90 2200 9500 20 d 160
        \\ + noise hp 3200 .7 d 10
        \\ + steel [1900|1600|1340] 14 .93 240 at 25 v .7
        ,
    },
    .{
        .seconds = &.{ 0.34372, 0.43941, 0.46106 },
        .line =
        \\burst db 1 = shards 420>18@420 [1700|1300|1000] 9200 [50|70|90] h 30 d [360|460|580]
        \\ + noise lp 7000>1200@80 .9 dr 1.8 d 170
        \\ + modes [165|139|117] 1:1:150 1.7:.7:80
        \\ + steel [1250|1050|880] 18 .94 [320|420|540] v .5
        ,
    },
    .{
        .seconds = &.{ 0.75078, 0.88487, 0.98013 },
        .line =
        \\burst! db 4 room .8 .2 6500 = noise hp 1300 .7 dr 1 d 28
        \\ + shards 600>14@760 900 9500 95 h 60 d 860
        \\ + noise lp 8500>700@240 .85 dr 2.5 d 420
        \\ + modes 86 1:1:360 1.7:.8:200 v 1.2
        \\ + steel 700 26 .95 900 v .6
        \\ + shards 160>8@700 2500 9500 130 at 260 d 800 v .5
        ,
    },
    .{
        .seconds = &.{ 0.36012, 0.35975, 0.41187 },
        .line =
        \\hotburst db 0 = noise lp 7000>520@200 1.1 dr 2.4 h 15 d [260|330|420]
        \\ + modes [118|100|85] 1:1:210 1.7:.7:110 v 1.1
        \\ + noise hp 2600 .8 rough 60 .6 at 40 h 90 d 280 v .5
        ,
    },
    .{
        .seconds = &.{ 0.35934, 0.42734, 0.50819 },
        .line =
        \\whirl db -6 = noise bp 900>1900@300 1 dr 1.2 am 10>22@300 .8 a 20 h 290 d 120
        \\ + fm 392 2.76 1 .1 am 10>22@300 .8 h 290 d 120 v .4
        ,
    },
    .{
        .seconds = &.{ 0.37059, 0.44069, 0.52409 },
        .line =
        \\home db -4 tuned = shards 60>240@240 1800>3200@240 9000 40 a 20 h 220 d 60
        \\ + modes 1175 1:1:200 2.76:.5:110 at 240
        ,
    },
    .{
        .seconds = &.{ 0.26456, 0.31491, 0.37438 },
        .line =
        \\out db -2 = shards 300>20@300 1500 7000 40 d 340
        \\ + noise lp 5000>900@100 .9 dr 1.6 d 200
        \\ + modes 170 1:1:120 v .8
        ,
    },
    .{
        .seconds = &.{ 0.08297, 0.10088, 0.12006 },
        .line =
        \\kneel db -8 = modes 150 1:1:100 1.7:.6:60
        \\ + noise lp 1500 .8 d 70 v .8
        ,
    },
    .{ .seconds = &.{ 0.04944, 0.05878, 0.06991 }, .line = "step db -14 = noise lp 1200 .8 d 60" },
    .{
        .seconds = &.{ 0.26659, 0.31778, 0.36966, 0.29831, 0.35069, 0.40287 },
        .line =
        \\hit2 db 0 = @splash1 st 3
        ,
    },
});
