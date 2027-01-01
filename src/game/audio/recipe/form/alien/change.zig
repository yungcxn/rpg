//! the alien's change: the air is cut like cloth, wet limbs take hold, he is gone in a swallow

const machine = @import("engine:audio/made/machine.zig");

pub const sounds = machine.sounds("alien_change", &.{
    .{
        .seconds = &.{ 0.16672, 0.19837, 0.23591 },
        .line =
        \\seam db -6 = noise bp 1500>4200@180 1.3 dr 1.5 rough 57 .6 a 12 h 150 d 40
        \\ + steel 1300 10 .85 160 v .3
        ,
    },
    .{
        .seconds = &.{ 0.83697, 0.8715, 0.91116 },
        .line =
        \\part db -4 room .8 .25 1500 = noise lp 900>260@240 1 dr 1.8 a 30 h 90 d 200
        \\ + saw 61.7 5 26 lp 900 1.2 dr 1.4 rough 9 .5 a 60 h 120 d 200 v .7
        \\ + shards 120>30@160 900 3000 18 d 180 v .4
        ,
    },
    .{
        .seconds = &.{ 0.16872, 0.20062, 0.23859 },
        .line =
        \\limbs db -4 = noise bp 520>1700@90>600@180 1.2 dr 1.5 a 50 h 40 d 90
        \\ + noise bp 700>2100@80>700@170 1.2 dr 1.4 at 46 a 40 h 30 d 90 v .8
        \\ + noise lp 1200 1 rough 34 .7 dr 1.3 a 20 h 110 d 60 v .5
        ,
    },
    .{
        .seconds = &.{ 0.22144, 0.26334, 0.31316 },
        .line =
        \\grip db 2 = noise lp 3200>600@50 .9 dr 2 d 110
        \\ + modes 172 1:1:80 1.6:.8:50
        \\ + noise lp 2700>520@50 .9 dr 2 at 41 d 100 v .8
        \\ + modes 146 1:1:80 1.6:.8:50 at 41 v .8
        \\ + noise lp 3600>700@50 .9 dr 1.9 at 104 d 90 v .7
        \\ + modes 196 1:1:70 1.6:.8:44 at 104 v .7
        \\ + noise lp 2400>460@60 .9 dr 2.1 at 137 d 130 v .9
        ,
    },
    .{
        .seconds = &.{ 0.15488, 0.18416, 0.219 },
        .line =
        \\strain db -6 = ticks 205>168@160 780 5 a 10 h 130 d 40 v .7
        \\ + ticks 236>181@150 1120 5 at 38 a 10 h 100 d 40 v .5
        \\ + noise bp 1300 1 rough 24 .8 a 20 h 110 d 60 v .5
        ,
    },
    .{
        .seconds = &.{ 0.77116, 0.85062, 0.85034 },
        .line =
        \\fetch! db 8 room .8 .16 1900 = noise bp 380>2600@180>200@330 .9 dr 2.3 a 150 h 40 d 180
        \\ + noise lp 1300>4200@170>300@300 .9 dr 2 rough 31 .5 a 120 h 60 d 150 v .8
        \\ + shards 60>200@170 500 2200 26 h 160 d 80 v .6
        \\ + modes 98 1:1:220 1.5:.8:130 at 186 v 1.1
        \\ + noise lp 5200>500@90 .9 dr 2.3 at 186 d 190 v .9
        ,
    },
    .{
        .seconds = &.{ 0.10925, 0.12503, 0.15281 },
        .line =
        \\shut db 0 = noise hp 1900 .7 dr 1.1 d 14
        \\ + noise bp 4200>1300@60 1.3 dr 1.6 rough 57 .5 d 90
        \\ + modes 330 1:1:60 1.7:.7:40 v .7
        \\ + noise lp 1500>400@60 .9 dr 1.6 at 10 d 130 v .7
        ,
    },
    .{
        .seconds = &.{ 0.75256, 0.83219, 0.88459 },
        .line =
        \\spin db -11 room .9 .3 6000 = modes 2210 1:1:120 1.47:.7:90 2.9:.5:50
        \\ + modes 2160 1:.8:110 1.47:.6:80 at 62 v .7
        \\ + modes 2240 1:.8:120 1.47:.6:80 at 121 v .8
        \\ + modes 2180 1:.7:120 1.47:.6:80 at 176 v .6
        ,
    },
    .{
        .seconds = &.{ 0.18944, 0.22528, 0.26791 },
        .line =
        \\step db -2 = noise lp 2600>480@60 .9 dr 2 d 130
        \\ + modes 132 1:1:110 1.6:.8:60
        \\ + noise bp 500>1500@100>500@200 1.2 dr 1.4 at 40 a 50 h 40 d 110 v .7
        ,
    },
    .{
        .seconds = &.{ 0.20156, 0.23916, 0.28466 },
        .line =
        \\land db 0.5 = noise hp 1300 .7 dr 1 d 16
        \\ + noise lp 4600>460@110 .9 dr 2.3 d 260
        \\ + modes 96 1:1:230 1.55:.8:140 2.5:.6:70 v 1.1
        \\ + noise lp 1900>500@50 1 dr 1.6 at 78 d 90 v .6
        \\ + noise lp 1700>450@50 1 dr 1.6 at 142 d 90 v .5
        ,
    },
    .{
        .seconds = &.{ 0.27859, 0.33128, 0.39391 },
        .line =
        \\gulp db 2 = noise bp 420>2100@140>230@240 .9 dr 2.1 a 110 h 30 d 130
        \\ + modes 112 1:1:170 1.5:.8:100 at 160 v 1
        \\ + noise lp 1100 1 rough 34 .7 dr 1.4 a 60 h 90 d 80 v .5
        ,
    },
    .{
        .seconds = &.{ 0.18244, 0.21694, 0.25797 },
        .line =
        \\spit db -1 = noise bp 300>1900@60>700@180 1 dr 1.9 a 30 h 30 d 160
        \\ + modes 154 1:1:90 1.6:.8:50 v .7
        ,
    },
    .{
        .seconds = &.{ 0.19225, 0.22862, 0.27187 },
        .line =
        \\drop db -1 = noise lp 2300>420@70 .9 dr 2 d 170
        \\ + modes 124 1:1:120 1.7:.7:60
        \\ + noise bp 1100 .9 at 70 a 10 h 40 d 130 v .4
        \\ + noise lp 1600>500@40 1 at 128 d 80 v .6
        ,
    },
});
