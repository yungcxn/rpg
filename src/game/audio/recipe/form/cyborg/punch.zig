//! the cyborg's punch: an engine block in the shoulder, it catches, roars and strikes

const machine = @import("engine:audio/made/machine.zig");

pub const sounds = machine.sounds("cyborg_punch", &.{
    .{
        .seconds = &.{0.32809},
        .line =
        \\load1 db -5 size 0 = motor 82>110@240 4 .8 pk 600 2 dr .8 am 13>18@240 .7 h 220 d 110
        ,
    },
    .{
        .seconds = &.{0.34322},
        .line =
        \\load2 db -4 size 0 = motor 98>139@250 4 .8 pk 760 2 dr 1 am 17>25@250 .7 h 230 d 120
        \\ + noise lp 1800 .8 am 17>25@250 .9 h 230 d 100 v .4
        ,
    },
    .{
        .seconds = &.{0.36741},
        .line =
        \\load3 db -3 size 0 = motor 123>185@260 4 .9 pk 950 2 dr 1.2 am 23>35@260 .65 h 240 d 130
        \\ + noise bp 1700 1 dr .6 am 23>35@260 .9 h 240 d 110 v .5
        \\ + saw 61>92@260 3 14 lp 900 1.2 h 240 d 130 v .6
        ,
    },
    .{
        .seconds = &.{0.4055},
        .line =
        \\load4 db -1 size 0 = motor 165>262@270 4 .9 pk 1200 2.4 dr 1.5 am 32>50@270 .6 h 260 d 150
        \\ + noise bp 2300 1 dr .8 am 32>50@270 .8 h 260 d 130 v .6
        \\ + saw 82>131@270 5 20 lp 1700 1.3 dr .7 h 260 d 150 v .8
        \\ + modes 240 1:1:90 2.4:.8:54 v .6
        ,
    },
    .{
        .seconds = &.{0.687},
        .line =
        \\load5 db 1 size 0 room .5 .14 2400 = modes 180 1:1:180 2.4:.9:110 4.3:.6:60
        \\ + motor 220>392@300 4 1 pk 1700 2.6 dr 2 am 48>76@300 .5 h 310 d 280
        \\ + saw 110>196@300 7 28 lp 3400 1.3 dr 1.3 h 310 d 290
        \\ + noise bp 3000 .9 dr 1.2 am 48>76@300 .7 h 310 d 240 v .6
        \\ + sine 140>46@70 h 30 d 250 v .9
        ,
    },
    .{
        .line =
        \\hold load1 until load2,let,lift loop 1000 db -14 = motor 110 4 .8 pk 600 2 dr .8 am 18 .7
        ,
    },
    .{
        .line =
        \\hold load2 until load3,let,lift loop 1080 db -12 = motor 139 4 .8 pk 760 2 dr 1 am 25 .7
        \\ + noise lp 1800 .8 am 25 .9 v .3
        ,
    },
    .{
        .line =
        \\hold load3 until load4,let,lift loop 1140 db -10 = motor 185 4 .9 pk 950 2 dr 1.2
        \\    am 35 .65
        \\ + noise bp 1700 1 dr .6 am 35 .9 v .4
        \\ + saw 92.5 3 14 lp 900 1.2 v .6
        ,
    },
    .{
        .line =
        \\hold load4 until load5,let,lift loop 1240 db -8 = motor 262 4 .9 pk 1200 2.4 dr 1.5
        \\    am 50 .6
        \\ + noise bp 2300 1 dr .8 am 50 .8 v .5
        \\ + saw 131 5 20 lp 1700 1.3 dr .7 v .8
        ,
    },
    .{
        .line =
        \\hold load5 until let,swing loop 1420 db -5 = motor 392 4 1 pk 1700 2.6 dr 2 am 76 .5
        \\ + saw 98 7 28 lp 3000 1.3 dr 1.4 am 9.5 .3
        \\ + noise bp 3200 .9 dr 1.2 am 76 .7 v .5
        ,
    },
    .{
        .seconds = &.{ 0.14444, 0.17162, 0.20403 },
        .line =
        \\let db -4 = motor 165>330@90 4 .9 pk 1200 2 dr 1.4 a 4 h 70 d 100
        \\ + noise lp 2600 .9 dr .8 d 90 v .6
        ,
    },
    .{ .seconds = &.{ 0.15056, 0.17856, 0.21225 }, .line = "let1 db -3 = @let3 st 5" },
    .{ .seconds = &.{ 0.16856, 0.20034, 0.23822 }, .line = "let2 db -2 = @let3 st 3" },
    .{
        .seconds = &.{ 0.20034, 0.23822, 0.28328 },
        .line =
        \\let3 db -1 = motor 147>415@120 4 1 pk 1500 2.2 dr 1.8 a 4 h 100 d 140
        \\ + noise lp 5500>900@120 .9 dr 1.6 d 220 v .8
        \\ + sine 200>62@55 h 8 d 190
        ,
    },
    .{
        .seconds = &.{ 0.26966, 0.32069, 0.38134 },
        .line =
        \\let4 db 1 = motor 131>523@160 4 1 pk 1800 2.4 dr 2 a 4 h 140 d 180
        \\ + noise lp 6500>700@170 .9 dr 2 h 15 d 300 v .9
        \\ + sine 220>54@65 h 18 d 240
        \\ + saw 65>262@160 5 28 lp 3000 1.2 dr 1.4 a 4 h 140 d 180 v .7
        ,
    },
    .{
        .seconds = &.{ 0.63497, 0.69428, 0.73559 },
        .line =
        \\let5 db 3 room .6 .18 2200 = motor 110>740@220 4 1 pk 2200 2.4 dr 2.4 a 4 h 200 d 260
        \\ + noise lp 7500>500@260 .85 dr 2.5 h 40 d 460
        \\ + sine 240>42@90 h 45 d 340 v 1.2
        \\ + saw 55>370@220 7 34 lp 4500 1.2 dr 1.8 a 4 h 200 d 260 v .8
        ,
    },
    .{
        .seconds = &.{ 0.19066, 0.22672, 0.26947 },
        .line =
        \\swing db -6 = motor 110>247@80>139@190 4 .9 pk 900 2 dr 1.2 a 40 h 50 d 140
        \\ + noise bp 500>1600@80>600@190 1 dr .8 a 45 h 30 d 140 v .7
        ,
    },
    .{
        .seconds = &.{ 0.09525, 0.11328, 0.13469 },
        .line =
        \\jab db -4 = motor 220>392@50 4 .9 dr 1.4 h 40 d 70
        \\ + noise lp 3500 .9 dr 1 at 35 d 80
        ,
    },
    .{
        .seconds = &.{ 0.30138, 0.35822, 0.42578 },
        .line =
        \\lift db -6 = motor 98>220@280 4 .9 pk 900 2 dr 1.2 am 16>40@280 .6 a 20 h 240 d 100
        ,
    },
    .{
        .seconds = &.{ 0.18681, 0.23353, 0.28644, 0.18647, 0.22647, 0.28566 },
        .line =
        \\hit1 db 0 = sine [220|205|190]>[66|57|49]@55 h [10|16|24] d [190|240|300] v 1.2
        \\ + noise lp 5500>900@70 .9 dr 1.8 d 160
        \\ + motor [330|277|233]>[110|92|78]@110 4 1 dr 1.6 d [190|230|290] v .8
        \\ + noise hp 1800 .7 d 14
        ,
    },
    .{
        .seconds = &.{ 0.31631, 0.31631, 0.31631, 0.31553, 0.31588, 0.31644 },
        .line =
        \\hit2 db 0 = motor [247|208|175]>[494|415|349]@120 4 1 pk 1500 2 dr 2 h 110 d 60
        \\ + noise hp 1700 .7 d 14
        \\ + noise lp 4500>1000@60 .9 dr 1.6 at 115 d 140
        \\ + sine 210>56@55 at 115 h 10 d 210 v 1.1
        \\ + modes [250|210|176] 1:1:110 2.4:.8:66 4.3:.5:36 at 115 v .7
        ,
    },
    .{
        .seconds = &.{ 0.32097, 0.37991, 0.51847, 0.32103, 0.38009, 0.53391 },
        .line =
        \\hit3 db 1 = noise lp 5500>1200@45 .9 dr 1.8 d 80
        \\ + noise lp 5500>1000@45 .9 dr 1.8 at 62 d 80
        \\ + noise lp 6000>700@120 .9 dr 2 at 124 d 230
        \\ + sine 210>90@30 d 60
        \\ + sine 210>80@30 at 62 d 60
        \\ + sine 210>50@60 at 124 h 18 d 250 v 1.2
        \\ + 3+ steel 230 20 .9 420 at 124 v .5
        ,
    },
    .{
        .seconds = &.{ 0.39737, 0.38044, 0.39394, 0.39737, 0.39481, 0.39125 },
        .line =
        \\hit4 db 1 = steel [290|245|205] 22 .91 460
        \\ + noise lp 6500>600@180 .85 dr 2.1 d 300
        \\ + sine 220>50@65 h 22 d 260 v 1.1
        \\ + motor 139>70@240 4 1 pk 900 2 dr 1.8 at 60 h 80 d 220 v .7
        ,
    },
    .{
        .seconds = &.{ 0.41506, 0.41503, 0.41497, 0.41734, 0.40875, 0.40872 },
        .line =
        \\hit5 db 2 = motor 147>494@110 4 1 pk 1400 2 dr 2 h 108 d 20 v .8
        \\ + noise lp 7000>560@190 .85 dr 2.3 at 112 d 340
        \\ + modes [118|100|85] 1:1:260 2.4:.8:150 4.3:.6:80 at 112 v 1.1
        \\ + noise hp 1500 .7 at 112 d 20
        ,
    },
    .{
        .seconds = &.{ 0.61122, 0.6545, 0.75553 },
        .line =
        \\hit! db 4 room .6 .18 2000 = noise hp 1100 .7 d 30
        \\ + sine 240>38@120 h 70 d 500 v 1.3
        \\ + noise lp 8000>420@300 .8 dr 2.7 h 40 d 560
        \\ + motor 330>55@420 4 1 pk 1200 2 dr 2.2 h 60 d 480 v .8
        \\ + steel 160 26 .93 900 v .5
        \\ + noise lp 4500>500@200 .85 dr 2.2 at 170 d 400 v .7
        ,
    },
    .{
        .seconds = &.{ 0.30444, 0.36462, 0.47337 },
        .line =
        \\last db 2 = noise hp 1400 .7 d 22
        \\ + sine [235|220|205]>[54|46|40]@80 h 35 d [280|340|420] v 1.2
        \\ + noise lp 7000>[800|600|460]@200 .85 dr 2.3 h 20 d [300|380|480]
        \\ + motor [294|247|208]>[73|62|52]@260 4 1 dr 2 h 30 d [280|360|460] v .8
        \\ + 3+ noise lp 4200>600@160 .85 dr 2 at 140 d 340 v .7
        ,
    },
    .{
        .seconds = &.{ 0.65787, 0.77044, 0.83937 },
        .line =
        \\last! db 5 room .7 .2 2000 = @hit! st -2
        ,
    },
    .{
        .seconds = &.{ 0.22941, 0.29631, 0.39019 },
        .line =
        \\plate db -3 = steel [400|335|280] 20 .9 [260|340|440]
        \\ + noise lp 4500>1500@40 .9 dr 1 d 60 v .8
        \\ + 2+ motor 440>220@70 5 1 dr 1 at 50 d 110 v .5
        ,
    },
    .{
        .seconds = &.{ 0.32556, 0.39469, 0.46553 },
        .line =
        \\gasp db -4 = motor 262>65@320 4 1 pk 900 2 dr 1.4 am 40>9@320 .7 h 230 d 140
        \\ + noise hp 2400 .8 at 60 a 15 h 70 d 260 v .35
        ,
    },
    .{
        .seconds = &.{ 0.34663, 0.41213, 0.48972 },
        .line =
        \\pant db -9 = motor 73 4 .9 dr .8 am 9 .8 h 330 d 90
        \\ + noise bp 900 1 am 9 .9 h 330 d 90 v .4
        ,
    },
    .{
        .seconds = &.{ 0.308, 0.36628, 0.43556 },
        .line =
        \\burst db -1 = noise lp 6000>600@180 .85 dr 2.1 d 330
        \\ + sine 200>50@60 h 10 d 220
        \\ + steel 240 20 .9 380 v .5
        \\ + shards 120>12@360 500 2800 40 d 400 v .5
        ,
    },
    .{
        .seconds = &.{ 0.16328, 0.19406, 0.23316 },
        .line =
        \\flop db -5 = sine 150>46@60 h 10 d 180
        \\ + noise lp 1400 .8 dr .8 d 110
        \\ + steel 200 16 .84 240 v .5
        ,
    },
    .{
        .seconds = &.{ 0.41156, 0.48944, 0.58203 },
        .line =
        \\gust db -2 = noise lp 700>3800@130>500@420 .9 dr 2 a 25 h 90 d 380
        \\ + motor 82>165@130>73@400 4 1 dr 1.6 a 20 h 120 d 340 v .6
        ,
    },
    .{
        .seconds = &.{ 0.23541, 0.27984, 0.33275 },
        .line =
        \\shell db -2 = steel 310 20 .9 340
        \\ + sine 210>66@45 h 6 d 150
        \\ + noise lp 4500>1000@60 .9 dr 1.4 d 110
        ,
    },
    .{
        .seconds = &.{ 0.29113, 0.34863, 0.41469 },
        .line =
        \\ride db -6 = motor 110>165@220 4 .9 pk 900 2 dr 1.2 am 18>30@220 .6 a 30 h 190 d 130
        ,
    },
    .{
        .seconds = &.{ 0.16566, 0.197, 0.23425 },
        .line =
        \\toss db -3 = motor 131>330@110 4 .9 dr 1.4 h 80 d 110
        \\ + noise bp 600>1900@110 1 dr 1 a 30 h 30 d 140
        ,
    },
});
