//! the pirate's gun: the beast's head on its muzzle breathes, swallows its loads, growls and roars

const machine = @import("engine:audio/made/machine.zig");

pub const sounds = machine.sounds("gun", &.{
    .{
        .seconds = &.{ 0.22666, 0.22756, 0.22553 },
        .line =
        \\wind db -11.6 = noise form [560|440|340]>[840|660|510]@160 [1700|1450|1250] 2500
        \\    swell a 150 h 20 d 60
        \\ + 2+ saw [112|101] 2 18 form 420 1100 2300 rough 24 .6 a 60 h 80 d 60 v .5
        ,
    },
    .{
        .seconds = &.{ 0.15644, 0.15472, 0.20003 },
        .line =
        \\thrust db -7.6 = noise form [560|420|330]>[1100|860|660]@60 [2000|1650|1400] 2700
        \\    a 20 h 40 d 100
        \\ + saw [205|160|126]>[130|110|101]@120 2 22 form [780|620|480] 1250 2500 rough 31 .5
        \\    a 15 h 40 d [60|100|150] v .8
        ,
    },
    .{
        .seconds = &.{ 0.13372, 0.16838, 0.21331, 0.12384, 0.15322, 0.19703 },
        .line =
        \\hit db -1.6 = noise hp 2100 .7 d 8
        \\ + noise lp 2200>450@70 .9 dr 1.7 d 130
        \\ + saw [230|190|160]>[130|112|102]@90 3 30 form 760>480@90 1300 2600 rough 38 .6 dr 1
        \\    d [140|180|220] v .8
        ,
    },
    .{
        .seconds = &.{ 0.17297, 0.20709, 0.24628 },
        .line =
        \\turnwind db -11.6 = saw 104>132@180 2 20 form 380 1000 2200 rough 21 .7 a 40 h 110
        \\    d 60
        \\ + noise form 380 1000 2200 a 40 h 110 d 60 v .5
        ,
    },
    .{
        .seconds = &.{ 0.31438, 0.37391, 0.44394 },
        .line =
        \\whirl db -6.6 = noise form 360>820@140>340@340 1300 2400 dr .8 a 70 h 140 d 170
        \\ + saw 112>168@150>106@340 3 26 form 420>740@150>400@340 1200 2400 rough 27 .6 a 60
        \\    h 150 d 160 v .7
        ,
    },
    .{
        .seconds = &.{ 0.14519, 0.21644, 0.32709, 0.14719, 0.22253, 0.32778 },
        .line =
        \\turnhit db -1.6 = noise hp 1700 .7 dr 1 d 10
        \\ + saw [290|215|165]>[140|112|101]@130 3 34
        \\    form [1050|820|620]>[560|430|340]@130 [1600|1350|1150] 2600 rough 42 .7 dr 1.3
        \\    d [150|230|330]
        \\ + modes 400 1:1:30 2.4:.6:20 dr 1 v .8
        \\ + 3+ noise lp 1400>260@120 .9 dr 1.9 d 240 v .7
        ,
    },
    .{
        .seconds = &.{ 0.10256, 0.12197, 0.14503 },
        .line =
        \\catch db -10.6 = noise lp 1300 .8 d 45
        \\ + noise form 520 1200 2400 at 25 a 10 d 90 v .6
        ,
    },
    .{
        .seconds = &.{ 0.20756, 0.24738, 0.29419 },
        .line =
        \\up db -12.6 = noise form 380>600@190 1400 2500 swell a 180 h 10 d 60
        ,
    },
    .{
        .seconds = &.{ 0.17769, 0.24975, 0.29300 },
        .line =
        \\stamp db -1.6 = noise lp 950>210@80 .9 dr 1.8 d 170
        \\ + saw 150>101@140 3 28 form 520>340@140 950 2300 rough 26 .7 dr 1 at 30
        \\    d [170|250|340] v .8
        \\ + noise hp 2200 .7 d 8
        ,
    },
    .{
        .seconds = &.{ 0.24069, 0.28631, 0.34053 },
        .line =
        \\load1 db -6.6 = noise form 700>330@150 1100>700@150 2300 a 15 h 90 d 70
        \\ + sine 190>92@110 at 120 a 8 d 110 v .9
        \\ + modes 340 1:1:35 2.4:.5:22 at 250 dr .8
        ,
    },
    .{
        .seconds = &.{ 0.28194, 0.33516, 0.39834 },
        .line =
        \\load2 db -7.6 = shards 70>150@160 1300 3600 10 h 130 d 70 v .7
        \\ + modes 420 1:1:26 2.3:.5:18 at 90
        \\ + modes 370 1:1:26 2.3:.5:18 at 175
        \\ + sine 170>90@90 at 230 a 8 d 100 v .9
        ,
    },
    // only the third level has it: one sound, as that level makes it
    .{
        .seconds = &.{0.52875},
        .line =
        \\load3 size 0 st -3 db -7.6 = shards 240>420@120>70@300 900 3400 11 h 200 d 100
        \\ + noise form 640>340@220 1200 2400 at 60 a 30 h 120 d 110 v .7
        \\ + sine 160>86@100 at 330 a 8 d 110 v .9
        ,
    },
    .{
        .seconds = &.{ 0.16613, 0.19756, 0.23538 },
        .line =
        \\climb db -9.6 = noise lp 1300 .8 d 50
        \\ + saw 116 2 20 form 400 1000 2200 rough 23 .7 a 20 h 60 d 80 v .5
        \\ + noise lp 1300 .8 d 50 at 150
        ,
    },
    .{
        .seconds = &.{ 0.16663, 0.19813, 0.23563 },
        .line =
        \\mount db -7.6 = noise lp 1000 .8 dr 1 d 90
        \\ + saw 128>104@160 3 24 form 460 1050 2300 rough 25 .7 a 25 h 80 d 110 v .7
        ,
    },
    .{
        .seconds = &.{ 0.22572, 0.26841, 0.31922 },
        .line =
        \\stage1 db -6.6 = saw 140>118@200 3 22 form 480 1150 2400 rough 23 .7 dr .6 a 12
        \\    h 110 d 150
        \\ + noise form 480 1150 2400 rough 23 .7 a 10 h 100 d 150 v .7
        ,
    },
    .{
        .seconds = &.{ 0.29972, 0.35644, 0.42391 },
        .line =
        \\stage2 db -4.6 = saw 170>108@280 4 28 form 640>430@280 1200 2500 rough 28 .75 dr .9
        \\    a 10 h 170 d 180
        \\ + noise form 600 1250 2600 rough 28 .7 h 150 d 180 v .7
        \\ + modes 300 1:1:30 2.4:.5:20 v .6
        ,
    },
    .{
        .seconds = &.{0.63703},
        .line =
        \\stage3 size 0 st -3 db -2.6 = saw 210>101@420 5 34 form 860>400@420 1300 2600
        \\    rough 33 .8 dr 1.3 a 8 h 280 d 260
        \\ + noise form 860>420@420 1400 2800 rough 33 .7 h 240 d 260 v .8
        \\ + noise lp 2400>500@90 .9 dr 1.6 d 150 v .8
        ,
    },
    .{
        .line =
        \\hold stage1 until stage2,burst1 loop 1230 db -18.6 = saw 118 2 16 form 400 1050 2300
        \\    rough 21 .8 am 1.63 .7
        \\ + noise form 420 1150 2400 am 1.63 .8 v .7
        ,
    },
    .{
        .line =
        \\hold stage2 until stage3,burst2 loop 1290 db -16.6 = saw 109 3 22 form 420 1000 2300
        \\    rough 24 .8 am 1.55 .6
        \\ + noise form 440 1100 2400 am 1.55 .8 v .7
        ,
    },
    .{
        .line =
        \\hold stage3 until burst3 loop 1390 db -13.6 gl 1>1.4 = saw 103 4 28
        \\    form 460 950 2300 rough 29 .85 dr .8 am 2.88 .4
        \\ + noise form 520 1200 2600 rough 29 .7 v .7
        ,
    },
    .{
        .seconds = &.{ 0.37234, 0.42447, 0.52628 },
        .line =
        \\ball db 1.8 room .5 .1 2600 = noise hp 1400 .7 dr 1.2 d 13
        \\ + noise lp 6500>380@130 .9 dr 2.2 h 10 d [150|190|230] v .8
        \\ + saw [390|290|215]>[140|112|101]@180 4 40
        \\    form [1250|980|740]>[540|420|330]@170 [1800|1450|1200]>950@170 2700 rough 36 .75
        \\    dr 1.5 at 8 h 30 d [210|330|490] v 1.15
        ,
    },
    .{
        .seconds = &.{ 0.26034, 0.30863, 0.36822 },
        .line =
        \\chain db -1.6 = noise hp 1600 .7 dr 1.1 d 13
        \\ + noise lp 5000>600@110 .9 dr 2 d 190
        \\ + saw 300>150@120>220@200>118@330 3 36 form 900>560@330 1500 2700 rough 47 .8 dr 1.2
        \\    at 10 h 120 d 220 v .9
        ,
    },
    .{
        .seconds = &.{0.23844},
        .line =
        \\grape size 0 st -3 db -2.6 = noise form 900>500@140 1700 3000 rough 58 .8 dr 2 h 60
        \\    d 180
        \\ + shards 480>50@200 1100 4200 11 d 220 v .7
        \\ + noise lp 1400 .8 dr 1.4 d 90
        ,
    },
    .{
        .seconds = &.{ 0.25709, 0.30575, 0.36359 },
        .line =
        \\skid db -11.6 = noise bp 900>600@220 .9 rough 24 .7 a 20 h 130 d 160
        \\ + noise form 500 1200 2400 at 120 a 40 h 40 d 110 v .5
        ,
    },
    .{
        .seconds = &.{ 0.23203, 0.27594, 0.32816 },
        .line =
        \\flyball db -14.6 = noise form 420>330@240 1100 2300 a 50 h 100 d 130
        ,
    },
    .{
        .seconds = &.{ 0.25003, 0.29734, 0.35359 },
        .line =
        \\flychain db -13.6 = noise form 620 1500 2700 gate 17 .85 a 30 h 150 d 120
        ,
    },
    .{
        .seconds = &.{0.24409},
        .line =
        \\flygrape size 0 st -3 db -14.6 = noise form 800 2100 3300 rough 85 .8 a 20 h 90
        \\    d 100
        ,
    },
    .{
        .seconds = &.{ 0.13688, 0.16281, 0.19369, 0.14100, 0.16750, 0.19925 },
        .line =
        \\ballhit db -2.6 = noise hp 2000 .7 dr 1 d 11
        \\ + noise lp 2500>360@80 .9 dr 1.9 d 180
        \\ + modes 410 1:1:32 2.4:.6:22 dr 1
        \\ + modes 360 1:1:32 2.4:.6:22 at 62 dr 1 v .8
        ,
    },
    .{
        .seconds = &.{ 0.09503, 0.14609, 0.21978, 0.09094, 0.14888, 0.21750 },
        .line =
        \\chainhit db -3.6 = saw [240|190|150]>[150|122|102]@90 3 30
        \\    form [820|660|520] 1400 2600 rough 52 .8 dr 1.2 d [100|150|220]
        \\ + modes 440 1:1:28 2.4:.5:18 dr .8
        \\ + 2+ modes 380 1:1:28 2.4:.5:18 at 55 dr .8
        \\ + 3+ modes 330 1:1:32 2.4:.5:20 at 118 dr .8
        ,
    },
    .{
        .seconds = &.{0.16038},
        .line =
        \\grapehit size 0 db -4.6 = shards 440>70@110 1500 5200 7 h 10 d 70
        \\ + noise form 560 1450 2900 rough 61 .8 dr 1.4 d 190
        ,
    },
    .{
        .seconds = &.{ 0.34806, 0.41391, 0.49244 },
        .line =
        \\ballend db -7.6 = noise lp 900>280@90 .9 dr 1.3 d 140
        \\ + noise form 420>300@260 1000 2200 at 90 a 50 h 80 d 200 v .6
        ,
    },
    .{
        .seconds = &.{ 0.22409, 0.26650, 0.31691 },
        .line =
        \\chainend db -8.6 = shards 110>12@300 1200 3400 15 d 320
        \\ + noise lp 1000 .8 d 100 v .7
        ,
    },
    .{
        .seconds = &.{0.30581},
        .line =
        \\grapeend size 0 st -3 db -10.6 = noise form 700>420@240 1500 2700 rough 52 .8 a 10
        \\    h 40 d 210
        ,
    },
    .{
        .seconds = &.{ 0.27491, 0.32691, 0.38875 },
        .line =
        \\swing db -9.6 = noise form 380>760@230 1300 2500 swell a 220 h 20 d 90
        \\ + saw 104>140@230 2 22 form 420 1100 2300 rough 26 .7 swell a 220 d 60 v .5
        ,
    },
    .{
        .seconds = &.{ 0.37625, 0.40766, 0.47141 },
        .line =
        \\shot db 1.8 room .5 .1 2500 = noise hp 1200 .7 dr 1.2 d 14
        \\ + noise lp 6000>320@140 .9 dr 2.4 h 12 d [170|200|240] v .8
        \\ + saw [330|240|180]>[132|108|101]@210 4 40
        \\    form [1150|900|680]>[500|380|320]@200 [1700|1400|1150]>900@200 2600 rough 32 .75
        \\    dr 1.6 at 8 h 40 d [220|350|520] v 1.15
        ,
    },
    .{
        .seconds = &.{ 0.27384, 0.32566, 0.38725 },
        .line =
        \\slide db -11.6 = noise bp 900>520@260 .9 rough 27 .7 a 15 h 160 d 170
        \\ + saw 122>102@260 2 20 form 400 1000 2200 rough 22 .8 at 60 a 40 h 90 d 130 v .4
        ,
    },
    .{
        .seconds = &.{ 0.17253, 0.20516, 0.24397 },
        .line =
        \\bring db -8.6 = noise lp 1100>350@60 .9 dr 1.2 d 100
        \\ + noise form 560>380@120 1200 2300 at 40 a 20 h 30 d 120 v .6
        ,
    },
    .{
        .seconds = &.{ 0.07928, 0.12394, 0.19444, 0.08106, 0.11831, 0.18941 },
        .line =
        \\ram db -2.6 = noise hp 2100 .7 d 7
        \\ + modes [430|330|250] 1:1:34 2.4:.7:24 3.9:.4:14 dr 1.4
        \\ + saw [260|200|155]>[150|120|102]@80 3 30 form [900|700|530] 1300 2500 rough 40 .6
        \\    dr 1.1 d [90|140|210] v .8
        ,
    },
    .{
        .seconds = &.{ 0.22728, 0.32003, 0.33681, 0.23528, 0.32331, 0.40731 },
        .line =
        \\ram! db 0.4 = noise hp 1600 .7 dr 1 d 12
        \\ + noise lp 3200>300@110 .9 dr 2.1 d 230
        \\ + saw [290|240|205]>[118|108|101]@180 4 38 form 920>400@180 1400 2600 rough 37 .75
        \\    dr 1.5 h 20 d [240|310|390]
        \\ + modes 300 1:1:45 2.4:.6:30 dr 1.2 v .8
        ,
    },
    .{
        .seconds = &.{ 0.18103, 0.21528, 0.25600, 0.18000, 0.21531, 0.25453 },
        .line =
        \\fall db -8.6 = noise lp 850>250@90 .9 dr 1.3 d 160
        \\ + noise form 400>300@150 1000 2200 at 60 a 30 d 130 v .4
        ,
    },
    .{
        .seconds = &.{ 0.25406, 0.31122, 0.39131 },
        .line =
        \\burst1 db -1.6 = saw 190>104@220 3 32 form [640|520|420]>330@220 900 2200
        \\    rough 30 .8 dr 1.4 a 4 h 40 d [200|270|360]
        \\ + noise lp 850>210@120 .9 dr 2 a 4 h 20 d 240 v .7
        ,
    },
    .{
        .seconds = &.{ 0.48328, 0.51725, 0.59231 },
        .line =
        \\burst2 db 0.4 room .55 .12 2000 = noise hp 1200 .7 dr 1 d 14
        \\ + noise lp 3400>220@200 .9 dr 2.4 h 30 d 400
        \\ + saw 230>102@300 4 38 form 760>360@300 1200>850@300 2400 rough 34 .8 dr 1.5 h 90
        \\    d 330 v .95
        \\ + shards 150>14@420 500 2000 22 at 140 d 420 v .4
        ,
    },
    .{
        .seconds = &.{1.03028},
        .line =
        \\burst3 size 0 st -3 db 5 room .8 .17 2400 = noise hp 1000 .7 dr 1.4 d 24
        \\ + noise lp 6500>200@320 .85 dr 2.8 h 60 d 600
        \\ + saw 320>150@180>101@620 5 44 form 1050>620@200>360@620 1500>900@620 2700
        \\    rough 38 .85 dr 1.8 at 15 h 240 d 560 v 1.05
        \\ + tri 160>62@140 dr 1.3 h 40 d 480
        \\ + shards 200>10@700 400 2000 28 at 260 d 700 v .4
        ,
    },
    .{
        .seconds = &.{ 0.39894, 0.47444, 0.56413 },
        .line =
        \\drop db -9.6 = noise lp 750 .8 dr 1 rough 12 .8 h 160 d 260
        \\ + shards 60>9@380 350 1300 26 d 400 v .7
        \\ + noise form 380 950 2200 at 150 a 90 h 60 d 200 v .4
        ,
    },
});
