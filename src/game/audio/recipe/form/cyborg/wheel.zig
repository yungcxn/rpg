//! the cyborg's wheel: a saw wheel on a motor that never idles: it bites, heats and howls

const machine = @import("engine:audio/made/machine.zig");

pub const sounds = machine.sounds("cyborg_wheel", &.{
    .{
        .seconds = &.{ 0.36253, 0.43116, 0.51297 },
        .line =
        \\spin db -4 = motor 147>494@300 12 .8 lp 5200 .8 dr .8 a 15 h 290 d 130
        \\ + noise bp 900>2600@300 1.1 a 40 h 250 d 110 v .5
        ,
    },
    .{
        .line =
        \\hold drive until loose,down loop 900 db -10 bend 0>5 = motor 294 12 .8 lp 4200 .8 dr .8
        \\    am 24.4 .4
        \\ + saw 98 5 20 lp 900 1.2 dr .5 v .6
        ,
    },
    .{
        .line =
        \\hold throw until call,catch,hit loop 860 db -12 = motor 440 12 .8 lp 5200 .8 dr .6
        \\    am 36 .5
        ,
    },
    .{
        .line =
        \\hold grind until last,catch loop 700 db -8 bend 0>4 = motor 587 12 1 dr 1.4 am 43 .5
        \\ + noise hp 2600 .8 am 43 .8 v .6
        ,
    },
    .{
        .seconds = &.{ 0.16903, 0.201, 0.23903 },
        .line =
        \\swing db -6 = motor 247>494@80>330@180 12 .7 lp 4800 .8 a 35 h 40 d 130
        \\ + noise bp 700>2400@80>900@180 1.1 a 40 h 30 d 130 v .7
        ,
    },
    .{
        .seconds = &.{ 0.22031, 0.262, 0.31159 },
        .line =
        \\throw db -2 = motor 330>988@110 12 .8 lp 7000 .8 dr 1 a 6 h 100 d 160
        \\ + noise bp 700>3000@100 1 dr 1 a 10 h 60 d 160
        \\ + modes 300 1:1:70 2.3:.7:40 v .7
        ,
    },
    .{
        .seconds = &.{ 0.18872, 0.1925, 0.22669, 0.18897, 0.19266, 0.22969 },
        .line =
        \\hit1 db 0 = motor [740|622|523]>[440|370|311]@120 12 1 dr 1.6 h 40 d [120|160|210]
        \\ + noise hp 2400 .8 am 60 .6 h 50 d 150 v .7
        \\ + noise lp 5000>1100@50 .9 dr 1.6 d 120
        \\ + modes 160 1:1:110
        ,
    },
    .{
        .seconds = &.{ 0.19428, 0.19428, 0.19428, 0.214, 0.214, 0.214 },
        .line =
        \\hit2 db 0 = motor [622|523|440]>[932|784|659]@110 12 1 dr 1.8 h 100 d 60
        \\ + shards 260>40@180 2200 7500 16 h 80 d 160 v .7
        \\ + modes 150 1:1:120
        \\ + noise hp 1900 .7 d 12
        ,
    },
    .{
        .seconds = &.{ 0.28519, 0.27716, 0.28037, 0.28516, 0.28537, 0.28544 },
        .line =
        \\hit3 db 1 = noise lp 5200>1000@60 .9 dr 1.8 d 150
        \\ + motor [523|440|370]>[262|220|185]@200 12 1 dr 2 h 60 d 220
        \\ + steel [420|353|297] 18 .9 340 v .7
        ,
    },
    .{
        .seconds = &.{ 0.27481, 0.27481, 0.27481, 0.27694, 0.27834, 0.27834 },
        .line =
        \\hit4 db 1 = motor [880|740|622] 12 1 dr 1.8 am 34 .8 h 170 d 100
        \\ + noise hp 2400 .8 am 34 .9 h 170 d 120 v .7
        \\ + modes 140 1:1:140
        \\ + noise lp 5000>900@60 .9 dr 1.6 d 130
        ,
    },
    .{
        .seconds = &.{ 0.35109, 0.41744, 0.49644 },
        .line =
        \\last db 1 = noise lp 7000>700@160 .85 dr 2.1 d 290
        \\ + motor 988>247@200 12 1 dr 1.8 d 280
        \\ + steel 300 22 .92 520 v .7
        \\ + modes 105 1:1:190
        ,
    },
    .{
        .seconds = &.{ 0.49588, 0.54972, 0.64384 },
        .line =
        \\last! db 4 room .5 .16 2600 = noise hp 1200 .7 dr 1 d 30
        \\ + motor 1175>123@380 12 1 dr 2.2 h 70 d 480
        \\ + noise lp 8500>520@280 .8 dr 2.6 h 30 d 520
        \\ + modes 78 1:1:360 1.7:.8:200 v 1.2
        \\ + shards 340>12@600 1800 8000 24 at 60 d 640 v .5
        ,
    },
    .{
        .seconds = &.{ 0.25859, 0.3075, 0.36569 },
        .line =
        \\call db -5 = motor 330>740@230 12 .7 lp 5200 .8 swell a 230 d 80
        \\ + modes 440 1:1:60 2.3:.6:34
        ,
    },
    .{
        .seconds = &.{ 0.14869, 0.18059, 0.21491 },
        .line =
        \\catch db -1 = modes 250 1:1:120 2.3:.9:74 4.1:.6:40
        \\ + motor 740>247@150 12 .8 lp 5000 .8 dr .8 d 190 v .8
        \\ + noise lp 4200>1000@50 .9 dr 1.6 d 120
        ,
    },
    .{
        .seconds = &.{ 0.21641, 0.25738, 0.30606 },
        .line =
        \\stop db -4 = motor 494>123@220 12 .9 lp 4200 .8 dr .7 d 260
        \\ + modes 300 1:1:60 2.3:.7:34 at 160
        ,
    },
    .{
        .seconds = &.{ 0.29316, 0.34859, 0.41453 },
        .line =
        \\split db 0 = steel 520 20 .92 400
        \\ + motor 440>880@110 12 .8 dr 1 h 90 d 110
        \\ + motor 466>1047@110 12 .8 dr 1 at 30 h 80 d 110 v .8
        ,
    },
    .{
        .seconds = &.{ 0.35675, 0.41997, 0.50453 },
        .line =
        \\clap db 1 = steel 340 22 .92 520
        \\ + noise lp 5500>900@70 .9 dr 1.9 d 180
        \\ + modes 140 1:1:160
        ,
    },
    .{
        .seconds = &.{ 0.64919, 0.74497, 0.92034 },
        .line =
        \\clap! db 3 = steel 260 26 .94 900
        \\ + steel 292 24 .94 800 at 16
        \\ + noise lp 7500>700@160 .85 dr 2.3 d 320
        \\ + modes 95 1:1:260 v 1.1
        \\ + noise hp 1400 .7 dr 1 d 24
        ,
    },
    .{
        .seconds = &.{ 0.13912, 0.16834, 0.20025 },
        .line =
        \\down db -3 = modes 180 1:1:130 2.3:.8:74
        \\ + noise lp 3000>800@60 .9 dr 1.6 d 130
        \\ + motor 165>294@120 12 .8 lp 3600 .8 dr .7 h 100 d 80 v .6
        ,
    },
    .{
        .seconds = &.{ 0.22144, 0.26438, 0.31447 },
        .line =
        \\drive db -3 = motor 147>392@180 12 .9 lp 4600 .8 dr 1.2 a 8 h 170 d 90
        \\ + shards 120 600 3000 16 h 170 d 100 v .4
        ,
    },
    .{
        .seconds = &.{ 0.22147, 0.26012, 0.30938 },
        .line =
        \\hook db 0 = noise hp 1700 .7 dr 1 d 14
        \\ + steel 470 18 .9 300
        \\ + motor 392>247@100 12 1 dr 1.4 h 60 d 120 v .8
        ,
    },
    .{
        .seconds = &.{ 0.14809, 0.17606, 0.20934 },
        .line =
        \\shove db -1 = noise lp 4500>800@80 .9 dr 1.7 d 180
        \\ + modes 150 1:1:140
        ,
    },
    .{
        .seconds = &.{ 0.29197, 0.34722, 0.41287 },
        .line =
        \\load2 db -1 = motor 247>1175@260 12 .9 lp 8000 .8 dr 1.2 a 10 h 250 d 90
        \\ + saw 82>165@260 5 22 lp 2200 1.2 dr .9 h 250 d 90 v .6
        ,
    },
    .{
        .seconds = &.{ 0.24966, 0.29697, 0.35306 },
        .line =
        \\loose db 2 = noise lp 7500>800@160 .85 dr 2.2 d 320
        \\ + motor 440>1319@130 12 1 dr 1.6 h 100 d 200
        \\ + modes 110 1:1:200
        \\ + noise hp 1500 .7 dr 1 d 20
        ,
    },
    .{
        .seconds = &.{ 0.39775, 0.47303, 0.5625 },
        .line =
        \\fire db -4 = noise bp 1000>2600@200 .9 dr 1.6 rough 30 .5 a 15 h 180 d 280
        ,
    },
    .{
        .seconds = &.{ 0.2325, 0.27737, 0.32987 },
        .line =
        \\drink db -4 = noise bp 2800>800@220 1 dr 1.4 rough 30 .5 swell a 220 d 60
        \\ + motor 440>880@220 12 .7 lp 5200 .8 swell a 220 d 60 v .6
        ,
    },
    .{
        .seconds = &.{ 0.22528, 0.26791, 0.31922 },
        .line =
        \\pull db -3 = motor 220>588@200 12 .8 lp 5200 .8 dr .9 h 190 d 80
        \\ + noise bp 800>2400@200 1 h 180 d 90 v .5
        ,
    },
    .{ .seconds = &.{ 0.41997, 0.50453, 0.60188 }, .line = "ram db 1 = @clap st -3" },
    .{
        .seconds = &.{ 0.17825, 0.212, 0.25209 },
        .line =
        \\leap db -3 = noise bp 600>2800@90 1 dr 1.2 a 15 h 40 d 160
        \\ + motor 294>740@110 12 .7 lp 5000 .8 h 90 d 90 v .6
        ,
    },
    .{
        .seconds = &.{ 0.13087, 0.15559, 0.18506 },
        .line =
        \\falls db -4 = modes 130 1:1:120 1.7:.7:70
        \\ + noise lp 2600>700@80 .9 dr 1.4 d 160
        ,
    },
    .{
        .seconds = &.{ 0.0765, 0.09106, 0.10834 },
        .line =
        \\land db -9 = modes 150 1:1:90
        \\ + noise lp 1500 .8 d 70 v .8
        ,
    },
});
