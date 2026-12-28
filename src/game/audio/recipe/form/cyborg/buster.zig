//! the cyborg's buster: a turbine cranks, shifts up five gears, slips into a shock wave

const machine = @import("engine:audio/made/machine.zig");

pub const sounds = machine.sounds("cyborg_buster", &.{
    .{
        .seconds = &.{0.34034},
        .line =
        \\load1 db -5 size 0 = ticks 26>40@180 700 26 h 170 d 60
        \\ + motor 130>220@260 9 .7 lp 2600 .8 dr .4 a 20 h 210 d 120
        ,
    },
    .{
        .seconds = &.{0.36556},
        .line =
        \\load2 db -4 size 0 = modes 300 1:1:70 2.3:.8:44 4.1:.6:26
        \\ + noise lp 2600 .8 d 40 v .7
        \\ + motor 220>370@280 9 .7 lp 3400 .8 dr .5 a 20 h 230 d 130
        \\ + saw 55>73@280 5 18 lp 900 1.3 dr .4 h 240 d 130 v .7
        ,
    },
    .{
        .seconds = &.{0.43016},
        .line =
        \\load3 db -3 size 0 = modes 270 1:1:80 2.3:.8:50 4.1:.6:30
        \\ + modes 270 1:.7:60 2.3:.7:40 at 60
        \\ + motor 294>494@300 9 .7 lp 4400 .8 dr .6 at 40 a 20 h 240 d 140
        \\ + saw 73>98@300 5 20 lp 1300 1.3 dr .6 h 270 d 150 v .8
        \\ + noise bp 1200>2400@300 1.4 a 60 h 220 d 140 v .3
        ,
    },
    .{
        .seconds = &.{0.44778},
        .line =
        \\load4 db -1 size 0 = modes 230 1:1:110 2.3:.9:70 4.1:.7:40 6.6:.5:24
        \\ + noise hp 1500 .7 d 14
        \\ + motor 440>740@320 9 .7 lp 6000 .8 dr .8 a 15 h 280 d 160
        \\ + saw 98>131@320 7 24 lp 2000 1.3 dr .8 h 290 d 170
        \\ + noise hp 2800 .8 at 90 a 15 h 60 d 200 v .4
        ,
    },
    .{
        .seconds = &.{0.71256},
        .line =
        \\load5 db 1 size 0 room .5 .14 3000 = modes 180 1:1:240 2.3:.9:150 4.1:.8:90 6.6:.5:40
        \\ + noise hp 1300 .7 d 20
        \\ + motor 660>1175@340 9 .8 lp 8000 .8 dr 1 a 10 h 330 d 260
        \\ + saw 131>196@340 7 30 lp 3400 1.3 dr 1.2 h 330 d 280
        \\ + sine 150>48@70 h 30 d 260 v 1
        \\ + noise hp 2400 .8 at 110 a 15 h 160 d 260 v .5
        ,
    },
    .{
        .line =
        \\hold load1 until load2,shot loop 1000 db -14 = motor 220 9 .7 lp 2400 .8 dr .3 am 24.4 .3
        ,
    },
    .{
        .line =
        \\hold load2 until load3,shot loop 1050 db -12 = motor 370 9 .7 lp 3200 .8 dr .4 am 20 .3
        \\ + saw 73.3 5 16 lp 800 1.3 dr .4 v .7
        ,
    },
    .{
        .line =
        \\hold load3 until load4,shot loop 1150 db -10 = motor 494 9 .8 lp 4200 .8 dr .5 am 27 .35
        \\ + saw 98 5 18 lp 1200 1.3 dr .6 v .8
        \\ + noise bp 2200 1.4 v .25
        ,
    },
    .{
        .line =
        \\hold load4 until load5,shot loop 1250 db -8 = motor 740 9 .8 lp 5600 .8 dr .7 am 36 .35
        \\ + saw 131 7 22 lp 1800 1.3 dr .8 v .9
        \\ + noise bp 3000 1.2 v .35
        ,
    },
    .{
        .line =
        \\hold load5 until shot loop 1450 db -5 = motor 1175 9 .9 lp 7500 .8 dr .9 am 48 .4 v .8
        \\ + saw 98 7 28 lp 2600 1.3 dr 1.3 am 12.4 .4
        \\ + noise bp 3800 1 v .5
        ,
    },
    .{
        .seconds = &.{ 0.104, 0.11672, 0.131 },
        .line =
        \\shot db -3 size 2 = noise lp 6000>1500@60 .9 dr 1 d 120
        \\ + ticks 14 900 22 d 60 v .6
        \\ + sine 230>84@40 d 120
        ,
    },
    .{
        .seconds = &.{ 0.14028, 0.15747, 0.17675 },
        .line =
        \\shot1 db -2 size 2 = noise lp 6500>1300@80 .9 dr 1.3 d 160
        \\ + motor 740>294@110 7 .8 dr .7 d 160 v .7
        \\ + sine 240>74@45 d 150
        ,
    },
    .{
        .seconds = &.{ 0.18381, 0.20919, 0.23159 },
        .line =
        \\shot2 db -1 size 2 = noise lp 7000>1100@110 .9 dr 1.6 d 210
        \\ + motor 660>220@140 7 .9 dr .9 h 20 d 200 v .8
        \\ + sine 240>66@55 h 8 d 190
        \\ + modes 300 1:1:80 2.3:.8:50 4.1:.6:28 v .5
        ,
    },
    .{
        .seconds = &.{ 0.29628, 0.34047, 0.37328 },
        .line =
        \\shot3 db 0 size 2 = noise lp 7500>900@150 .9 dr 1.8 h 10 d 280
        \\ + motor 587>147@190 7 1 dr 1.1 h 30 d 260 v .8
        \\ + sine 250>58@65 h 15 d 250 v 1.1
        \\ + noise hp 2600 .8 at 120 a 15 h 30 d 200 v .35
        ,
    },
    .{
        .seconds = &.{ 0.41647, 0.47956, 0.52531 },
        .line =
        \\shot4 db 2 size 2 = noise lp 8000>700@200 .85 dr 2.1 h 25 d 380
        \\ + motor 494>98@250 7 1 dr 1.4 h 50 d 340 v .8
        \\ + sine 260>50@80 h 30 d 330 v 1.1
        \\ + steel 210 22 .91 500 v .5
        \\ + noise hp 2600 .8 at 170 a 15 h 60 d 260 v .4
        ,
    },
    .{
        .seconds = &.{ 0.92978, 0.95741, 1.05775 },
        .line =
        \\shot5 db 5 size 2 room .8 .2 2600 = motor 1175>1480@60 9 .9 dr 1 h 50 d 20 v .5
        \\ + modes 180 1:1:260 2.3:.9:160 4.1:.7:80 at 60 v .7
        \\ + noise lp 9500>520@340 .8 dr 2.6 at 65 h 50 d 660
        \\ + motor 392>49@420 7 1 dr 1.8 at 65 h 100 d 560 v .9
        \\ + sine 280>38@120 at 65 h 90 d 540 v 1.2
        \\ + noise hp 2400 .8 at 420 a 20 h 160 d 340 v .4
        ,
    },
    .{
        .line =
        \\hold shot2 until hit loop 650 db -14 = noise bp 1500 1 dr .6 am 22 .5
        \\ + motor 330 7 .9 lp 3000 .8
        ,
    },
    .{
        .line =
        \\hold shot4 until hit loop 720 db -10 = noise bp 1100 .9 dr 1 am 17 .6
        \\ + motor 220 7 1 lp 2600 .8 dr .8
        ,
    },
    .{
        .line =
        \\hold shot5 until hit loop 800 db -7 = noise bp 800 .8 dr 1.4 am 12.5 .6
        \\ + motor 147 7 1 lp 2600 .8 dr 1.2
        \\ + noise hp 3500 .8 am 12.5 .8 v .3
        ,
    },
    .{
        .seconds = &.{ 0.12675, 0.14222, 0.15966, 0.12681, 0.14009, 0.16103 },
        .line =
        \\hit db -4 size 2 = noise lp 6000>1300@70 .9 dr 1.3 d 140
        \\ + steel 420 14 .85 160 v .7
        \\ + sine 220>84@40 d 110
        ,
    },
    .{
        .seconds = &.{ 0.17644, 0.198, 0.22225, 0.16919, 0.18991, 0.21459 },
        .line =
        \\hit1 db -3 size 2 = noise lp 6000>1100@90 .9 dr 1.5 d 180
        \\ + steel 370 16 .87 220 v .8
        \\ + sine 220>74@45 d 140
        ,
    },
    .{
        .seconds = &.{ 0.26472, 0.29716, 0.33353, 0.26409, 0.29644, 0.33275 },
        .line =
        \\hit2 db -1 size 2 = noise lp 6500>1000@60 .9 dr 1.6 d 110
        \\ + noise lp 5200>800@120 .9 dr 1.7 at 70 d 230
        \\ + sine 220>62@55 at 70 d 200 v 1.1
        \\ + ticks 40>16@200 600 24 at 40 h 120 d 120 v .4
        ,
    },
    .{
        .seconds = &.{ 0.30272, 0.33969, 0.38141, 0.32088, 0.34719, 0.40628 },
        .line =
        \\hit3 db 0 size 2 = steel 270 20 .9 420
        \\ + noise lp 7000>800@160 .9 dr 1.9 d 300
        \\ + motor 440>110@220 5 1 dr 1.2 d 300 v .6
        \\ + sine 230>54@65 h 15 d 250 v 1.1
        ,
    },
    .{
        .seconds = &.{ 0.51338, 0.57622, 0.64675, 0.50447, 0.56622, 0.63553 },
        .line =
        \\hit4 db 2 size 2 = noise lp 7500>600@220 .85 dr 2.2 h 20 d 400
        \\ + steel 200 24 .92 700 v .7
        \\ + sine 240>46@80 h 30 d 340 v 1.2
        \\ + noise lp 4200>700@160 .9 dr 1.8 at 130 d 280 v .7
        ,
    },
    .{
        .seconds = &.{ 0.78022, 0.86947, 0.92097, 0.75856, 0.84213, 0.88469 },
        .line =
        \\hit5 db 4 size 2 room .7 .2 2400 = noise lp 8500>420@320 .8 dr 2.6 h 50 d 640
        \\ + sine 260>38@110 h 70 d 480 v 1.2
        \\ + motor 330>55@420 5 1 dr 1.6 h 50 d 520 v .7
        \\ + steel 160 26 .93 1000 v .5
        \\ + shards 140>9@700 600 3600 50 at 150 d 760 v .5
        ,
    },
    .{ .seconds = &.{ 0.30272, 0.33969, 0.38141 }, .line = "hit2! = @hit3" },
    .{
        .seconds = &.{ 0.23953, 0.26887, 0.30178 },
        .line =
        \\burst db -1 size 2 = noise lp 6000>800@140 .9 dr 1.6 d 270
        \\ + sine 210>56@55 h 8 d 210
        \\ + shards 150>14@300 700 4000 36 at 30 d 340 v .5
        ,
    },
    .{
        .seconds = &.{ 1.04222, 1.10213, 1.20013 },
        .line =
        \\burst! db 4 size 2 room .9 .22 2400 = motor 1480>98@700 9 1 dr 2 h 120 d 680
        \\ + noise hp 1000 .7 d 36
        \\ + noise lp 8000>500@200 .85 dr 2.4 d 320
        \\ + sine 270>34@140 h 100 d 620 v 1.1
        \\ + noise lp 5000>500@260 .85 dr 2.2 am 24>7@700 .8 at 160 h 200 d 560 v .8
        \\ + noise hp 2600 .8 at 480 a 30 h 200 d 380 v .4
        ,
    },
    .{
        .seconds = &.{ 0.28959, 0.34441, 0.40956 },
        .line =
        \\grit db -9 = shards 80>10@360 600 3000 30 h 60 d 380
        \\ + ticks 30>9@350 900 20 h 200 d 200 v .5
        ,
    },
    .{
        .seconds = &.{ 0.10362, 0.12325, 0.14656 },
        .line =
        \\moon db -6 = noise lp 5000>1300@60 .9 dr 1 d 130
        \\ + modes 420 1:1:60 2.3:.7:34 v .7
        \\ + sine 190>84@40 d 110
        ,
    },
    .{
        .seconds = &.{ 0.47447, 0.56422, 0.67272 },
        .line =
        \\whirl db -5 = motor 147>587@420 9 .8 lp 1500>6000@420 .8 dr .7 swell a 400 h 40 d 130
        \\ + ticks 18>70@420 800 18 swell a 400 d 80 v .5
        ,
    },
    .{
        .seconds = &.{ 0.22484, 0.26737, 0.31797 },
        .line =
        \\ring db -9 = motor 294>440@200 9 .7 lp 3600 .8 a 60 h 130 d 80
        ,
    },
    // the sign to press: steel bites, nothing else of the set rings like it
    .{
        .seconds = &.{0.28722},
        .line =
        \\ready db 0 size 0 = noise hp 1800 .7 d 12
        \\ + modes 440 1:1:300 2.76:.8:190 5.4:.5:70
        \\ + modes 220 1:1:340 v .7
        \\ + sine 180>84@30 d 80 v .6
        ,
    },
    .{
        .seconds = &.{0.22344},
        .line =
        \\press db -1 size 0 = modes 210 1:1:130 2.3:.9:84 4.1:.8:50 6.6:.5:26
        \\ + noise lp 3500>1200@50 .8 dr .6 d 90
        \\ + sine 200>66@45 d 150
        \\ + motor 294>494@160 9 .8 lp 5000 .8 dr .6 h 130 d 110 v .7
        ,
    },
    .{
        .seconds = &.{0.35384},
        .line =
        \\press! db 2 size 0 = modes 160 1:1:220 2.3:.9:140 4.1:.8:80 6.6:.6:40
        \\ + noise hp 1400 .7 d 24
        \\ + sine 220>50@65 h 20 d 260 v 1.1
        \\ + motor 440>988@220 9 .9 lp 7500 .8 dr 1 h 180 d 180 v .8
        \\ + noise hp 2600 .8 at 90 a 15 h 60 d 220 v .4
        ,
    },
    .{
        .seconds = &.{ 0.36559, 0.42297, 0.50141 },
        .line =
        \\blow! db 3 = motor 494>880@45 9 .9 dr .8 h 40 d 10 v .5
        \\ + noise hp 1200 .7 at 45 d 30
        \\ + sine 270>44@85 at 45 h 40 d 350 v 1.2
        \\ + noise lp 8000>600@200 .85 dr 2.3 at 45 d 420
        \\ + modes 160 1:1:240 2.3:.9:150 4.1:.8:90 6.6:.6:40 at 45 v .8
        ,
    },
    .{ .seconds = &.{ 0.88056, 0.92978, 0.95741 }, .line = "shot:heavy db 1 = @shot5 st 2" },
    .{
        .line =
        \\hold shot:heavy until hit loop 760 db -9 = noise bp 900 .8 dr 1.3 am 14 .6
        \\ + motor 165 7 1 lp 2600 .8 dr 1.1
        ,
    },
    .{ .seconds = &.{ 0.51338, 0.57622, 0.64675 }, .line = "hit:heavy db 1 = @hit4" },
    .{
        .seconds = &.{ 0.22066, 0.26241, 0.28741 },
        .line =
        \\hammer db 1 = modes 150 1:1:240 2.3:.9:150 4.1:.8:90 6.6:.6:44
        \\ + noise lp 5200>900@90 .9 dr 1.6 d 170
        \\ + sine 220>50@60 h 15 d 240 v 1.1
        \\ + ticks 60>20@180 700 22 at 60 h 90 d 120 v .4
        ,
    },
    .{
        .seconds = &.{ 0.43466, 0.51738, 0.61575 },
        .line =
        \\swell db -2 = motor 220>1175@480 9 .9 lp 2000>8000@480 .9 dr 1 swell a 460 d 60
        \\ + saw 49>110@480 7 30 lp 700>3500@480 1.3 dr 1.4 swell a 460 d 60
        ,
    },
    .{
        .seconds = &.{ 0.20284, 0.23969, 0.27228 },
        .line =
        \\ram db 0 = sine 210>48@65 h 18 d 250
        \\ + modes 190 1:1:150 2.3:.8:94 4.1:.6:50
        \\ + noise lp 3800>800@110 .9 dr 1.4 d 200
        ,
    },
    .{
        .seconds = &.{ 0.32675, 0.38859, 0.46213 },
        .line =
        \\bolts db -1 = shards 260>20@400 900 5200 40 h 60 d 440
        \\ + noise lp 6500>900@160 .9 dr 1.8 d 300
        \\ + steel 330 20 .9 420 v .7
        ,
    },
    .{
        .seconds = &.{ 0.16569, 0.19703, 0.23428 },
        .line =
        \\throw db -3 = motor 220>740@120 7 .8 dr .7 h 70 d 100
        \\ + noise bp 700>2600@110 1 dr .8 a 30 d 170
        ,
    },
    .{
        .seconds = &.{ 0.159, 0.18906, 0.22484 },
        .line =
        \\cut db -4 = steel 480 15 .87 220
        \\ + noise lp 5000>1400@60 .9 dr 1 d 120
        \\ + motor 660>330@60 7 .9 d 110 v .5
        ,
    },
    .{
        .seconds = &.{ 0.20741, 0.24666, 0.29331 },
        .line =
        \\pass db -5 = noise bp 700>2600@90>800@200 .9 dr 1.2 a 40 h 40 d 170
        \\ + motor 294>165@180 7 1 a 30 h 60 d 160 v .7
        ,
    },
    .{ .seconds = &.{ 0.57622, 0.64675, 0.72588 }, .line = "last db 1 = @hit4 st -2" },
    .{
        .seconds = &.{ 0.13128, 0.15525, 0.18319 },
        .line =
        \\land db -9 = modes 200 1:1:60 2.3:.7:36
        \\ + sine 135>54@50 d 160
        \\ + noise lp 1600 .8 d 60 v .5
        ,
    },
});
