//! the cyborg's rockets: jets light with a crack, scream as they fly, tear the air

const machine = @import("engine:audio/made/machine.zig");

pub const sounds = machine.sounds("cyborg_rockets", &.{
    .{
        .seconds = &.{ 0.24131, 0.28694, 0.34125 },
        .line =
        \\dash db -6 = noise lp 900>5200@70>1200@240 1 dr 1.4 a 12 h 60 d 220
        \\ + saw 90>210@100>120@240 5 24 lp 3000 1.2 dr .6 a 15 h 80 d 180 v .8
        ,
    },
    .{
        .seconds = &.{ 0.10278, 0.11831, 0.14072 },
        .line =
        \\cut db -5 = noise hp 2600 .7 d 24
        \\ + saw 392>196@40 3 20 dr .8 d 120 v .7
        \\ + steel 620 14 .86 150 v .6
        ,
    },
    .{
        .seconds = &.{ 0.11022, 0.13103, 0.15744 },
        .line =
        \\fin1 db -5 = noise hp 2200 .7 d 10
        \\ + modes 480 1:1:70 2.6:.8:40 5.1:.5:22
        \\ + motor 420>760@110 7 .5 lp 5000 .8 a 8 h 90 d 40 v .6
        ,
    },
    .{
        .seconds = &.{ 0.11644, 0.13834, 0.16469 },
        .line =
        \\fin2 db -5 = noise hp 2200 .7 d 10
        \\ + modes 540 1:1:70 2.6:.8:40 5.1:.5:22
        \\ + motor 500>900@110 7 .5 lp 5400 .8 a 8 h 90 d 40 v .6
        \\ + saw 147 3 14 lp 1600 1 h 60 d 90 v .5
        ,
    },
    .{
        .seconds = &.{ 0.13303, 0.15819, 0.18812 },
        .line =
        \\fin3 db -4 = noise hp 1900 .7 d 12
        \\ + modes 610 1:1:80 2.6:.8:46 5.1:.6:26
        \\ + motor 600>1080@120 7 .5 lp 5800 .8 a 8 h 100 d 50 v .6
        \\ + saw 196 5 18 lp 2200 1 h 80 d 100 v .6
        ,
    },
    .{
        .seconds = &.{ 0.15138, 0.176, 0.21416 },
        .line =
        \\fin4 db -4 = noise hp 1900 .7 d 12
        \\ + modes 690 1:1:80 2.6:.8:46 5.1:.6:26
        \\ + motor 720>1300@120 7 .5 lp 6400 .8 a 8 h 100 d 50 v .6
        \\ + saw 247 5 20 lp 3000 1 dr .4 h 90 d 110 v .7
        ,
    },
    .{
        .seconds = &.{ 0.20997, 0.24956, 0.30078 },
        .line =
        \\fin5 db -3 = noise hp 1600 .7 d 14
        \\ + modes 770 1:1:90 2.6:.8:50 5.1:.6:30
        \\ + motor 860>1560@130 7 .5 lp 7200 .8 a 8 h 110 d 60 v .6
        \\ + saw 294 7 24 ph 1500>4200@140 1 5 .6 dr .6 h 110 d 160 v .8
        ,
    },
    .{
        .seconds = &.{ 0.33725, 0.40097, 0.48256 },
        .line =
        \\full db -2 = modes 230 1:1:120 2.4:.9:80 4.6:.7:40
        \\ + noise hp 1500 .7 d 16
        \\ + saw 98>196@260 7 26 lp 900>6500@260 1.3 dr .8 a 40 h 200 d 190 v .9
        \\ + sine 130>60@50 d 180 v .8
        ,
    },
    .{
        .line =
        \\hold full until kick,cut loop 1200 db -13 = saw 98 5 16 lp 1500 1.2 dr .4
        \\ + noise bp 3200 1.4 am 18 .4 v .4
        ,
    },
    .{
        .seconds = &.{ 0.12356, 0.14694, 0.17478 },
        .line =
        \\kick db -3 = noise lp 6000>1200@80 .9 dr 1.2 h 8 d 150
        \\ + modes 310 1:1:60 2.5:.8:36
        \\ + sine 210>75@40 d 130 v .8
        ,
    },
    .{
        .seconds = &.{ 0.342, 0.342, 0.342 },
        .line =
        \\light db -4 = noise hp 1800 .7 dr 1 d 40
        \\ + noise lp 1200>7000@140 1 dr 1.6 a 6 h 120 d 220
        \\ + saw [196|165|131]>[587|494|392]@180 5 26 lp 6500 1 dr .8 a 10 h 150 d 160 v .7
        ,
    },
    .{
        .line =
        \\hold light until bang,cut loop 700 db -8 gl .6>1.2 bend -2>5 = saw 392 7 30 lp 5200 1.2
        \\    dr .7
        \\ + noise bp 2400 .9 dr .8 v .8
        \\ + sine 98 dr .6 v .5
        ,
    },
    .{
        .seconds = &.{ 0.2915, 0.34666, 0.41222 },
        .line =
        \\over db -7 = noise bp 900>3800@160>1400@320 1 dr .8 a 90 h 60 d 200
        \\ + saw 294>440@150>262@320 3 20 lp 4800 1 a 80 h 60 d 200 v .7
        ,
    },
    .{
        .line =
        \\hold over until bang loop 620 db -6 gl .7>1.4 bend 0>8 = saw 440 7 34 lp 7000 1.2 dr 1
        \\ + noise bp 3000 .9 dr 1 v .9
        ,
    },
    .{
        .seconds = &.{ 0.31512, 0.39959, 0.54103, 0.29769, 0.37706, 0.534 },
        .line =
        \\bang db 1 = noise hp 1500 .7 d 20
        \\ + noise lp 8000>[900|700|520]@200 .8 dr 2 h 20 d [330|420|540]
        \\ + sine [230|210|190]>[62|52|44]@80 h 20 d [240|300|380] v 1.1
        \\ + steel [330|280|230] 20 .9 [300|400|520] v .4
        \\ + 2+ noise lp 4200>600@160 .8 dr 1.6 at 90 d 320 v .7
        \\ + 3+ crackle 900>60@500 bp 2400 .8 at 60 h 100 d 480 v .5
        ,
    },
    .{
        .seconds = &.{ 0.36284, 0.431, 0.51253, 0.36847, 0.43547, 0.53106 },
        .line =
        \\bang2 db 1 = noise hp 1300 .7 d 14
        \\ + noise hp 1300 .7 at 46 d 24
        \\ + noise lp 7000>600@220 .8 dr 2 at 46 h 15 d 420
        \\ + sine 200>50@70 at 46 h 20 d 300 v 1.1
        \\ + clock 2600>900@260 bp 800 1 dr 1 at 46 d 380 v .7
        ,
    },
    .{
        .seconds = &.{ 0.88797, 0.96594, 1.11606 },
        .line =
        \\bang! db 4 room .7 .2 2600 = noise hp 1300 .7 dr 1 d 22
        \\ + noise lp 9500>1600@70 .9 dr 2.4 d 150
        \\ + sine 240>60@60 d 180
        \\ + noise lp 5200>380@240 1 dr 2.6 rough 26 .7 at 95 h 60 d 420
        \\ + sine 200>44@90 at 95 h 40 d 340 v 1.1
        \\ + noise lp 3400>260@300 1 dr 2.4 rough 18 .8 at 240 h 90 d 620 v .8
        \\ + saw 784>2093@70>523@420 5 26 hp 900 .8 at 30 a 20 h 60 d 420 v .35
        ,
    },
    .{
        .seconds = &.{ 0.37422, 0.445, 0.52919 },
        .line =
        \\burst db -3 = shards 180>14@400 800 5200 48 h 50 d 440
        \\ + steel 300 20 .9 400 v .8
        \\ + noise lp 4200>900@160 .9 d 220 v .7
        ,
    },
    .{
        .seconds = &.{ 0.10597, 0.12344, 0.14681 },
        .line =
        \\hop db -9 = noise lp 2400>900@80 .9 d 130
        \\ + sine 150>80@50 d 100
        ,
    },
    .{
        .seconds = &.{ 0.12241, 0.15013, 0.17828 },
        .line =
        \\land db -9 = sine 140>58@50 d 150
        \\ + modes 260 1:1:60 2.3:.7:36 v .6
        \\ + noise lp 1600 .8 d 60 v .6
        ,
    },
});
