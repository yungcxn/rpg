//! the captain's ship heard: fog, oak and canvas, a crew at its guns, her broadsides, her leaving

const machine = @import("engine:audio/made/machine.zig");
const great_guns = @import("captain/great_guns.zig");
const oak = @import("captain/oak.zig");
const rigging = @import("captain/rigging.zig");
const sailors = @import("captain/sailors.zig");
const signals = @import("captain/signals.zig");

const makers = great_guns.makers ++ oak.makers ++ rigging.makers ++ sailors.makers ++
    signals.makers;

pub const sounds = machine.sounds_with("ship", &makers, &.{
    .{
        .seconds = &.{ 0.28134, 0.28134, 0.58675 },
        .line =
        \\cloud db -13 glue 0 wide .5 = made ship.pipe [0|0|1] [280|280|570] 1650 v .7
        \\ + made ship.water [290|290|600] 700 10 v .55
        ,
    },
    .{
        .seconds = &.{ 0.31122, 0.32372, 0.51122 },
        .line =
        \\timber db 0.25 glue 0 wide .7 = made ship.drum [104|94|82] [0|0|0] v 1
        \\ + made ship.water [270|290|480] 850 25 1 v .6
        \\ + made ship.groan [260|280|460] 1 150 17 at 60 v .45
        \\ + 2+made ship.lids [1|5|10] 10 1.9 0 at 8 v .5
        \\ + 3+made ship.drum 84 0 at 235 v .7
        ,
    },
    .{
        .seconds = &.{ 0.22003, 0.24778, 0.34600 },
        .line =
        \\sails db -3.75 glue 0 wide .8 = made ship.canvas 0 1 [1.1|1.5|2.1] 1
        ,
    },
    .{
        .line =
        \\hold hold until lids,stage,fire,leave,end loop 4300 db -19 wide .7 = made
        \\    ship.feet 1.55 v .8
        \\ + made ship.groan 0 .55 160 17 v .5
        \\ + made ship.water 0 950 9 v .4
        \\ + made ship.canvas 0 0 1 v .35
        ,
    },
    .{
        .seconds = &.{0.90600},
        .line =
        \\leave1 db -7 glue 0 wide .5 = made ship.pipe 2 520 1650 v .6
        \\ + made ship.water 800 520 10 at 120 v .6
        ,
    },
    .{
        .seconds = &.{0.96866},
        .line =
        \\leave2 db -4 glue 0 wide .6 = made ship.drum 98 7 260 v .9
        \\ + made ship.away 1 215 1 1 at 420 v .55
        \\ + made ship.water 700 480 10 at 300 v .4
        ,
    },
    .{
        .seconds = &.{1.37347},
        .line =
        \\leave3 db -2.5 glue 0 wide .7 = made ship.pipe 2 480 1650 v .35
        \\ + made ship.drum 88 11 470 at 150 v .9
        \\ + made ship.away 1 225 1 1.05 at 800 v .6
        \\ + made ship.groan 800 2 140 16 at 420 v .5
        \\ + made ship.water 900 460 12 at 500 v .4
        ,
    },
    .{
        .seconds = &.{ 0.47259, 0.31072, 0.31072 },
        .line =
        \\lids1 db -5.5 glue 0 wide .7 = made ship.blades 5 [230|150|150] 2
        \\ + made ship.lids 2 [130|80|80] .9 v .5
        \\ + made ship.yah 1 330 2 [.9|.65|.65] at [170|70|70] v .6
        ,
    },
    .{
        .seconds = &.{ 0.42059, 0.42059, 0.42059 },
        .line =
        \\lids2 db -3.5 glue 0 wide .8 = made ship.blades 9 [330|320|230] 5
        \\ + made ship.lids 4 200 1 v .5
        \\ + made ship.yah 5 340 2 .85 110 at 70 v .8
        ,
    },
    .{
        .seconds = &.{0.38894},
        .line =
        \\lids3 db -2 glue 0 wide 1 = made ship.blades 16 270 8 v .9
        \\ + made ship.lids 6 250 1.1 v .5
        \\ + made ship.arr 9 260 2 .62 80 at 20 v 1
        \\ + made ship.feet 9 300 v .4
        ,
    },
    .{
        .seconds = &.{0.28306},
        .line =
        \\stage1 db -4 glue 0 wide .5 = made ship.hah 2 390 2 .95 30
        ,
    },
    .{
        .seconds = &.{0.33763},
        .line =
        \\stage2 db -2.5 glue 0 wide .8 = made ship.yah 6 400 2 .8 50
        \\ + made ship.blades 3 120 5 v .4
        ,
    },
    .{
        .seconds = &.{0.36397},
        .line =
        \\stage3 db -1 glue 0 wide 1 = made ship.raah 11 440 2 .42 35
        \\ + made ship.blades 7 130 8 v .45
        ,
    },
    .{
        .seconds = &.{0.80691},
        .line =
        \\fire1 db 1.5 glue .1 wide .7 = made ship.gun 1 1.2 0 .3
        \\ + made ship.gun 2 .4 170 .1 at 62 v .55
        ,
    },
    .{
        .seconds = &.{0.92350},
        .line =
        \\fire2 db 3.5 glue .1 wide .9 = made ship.gun 5 .4 210 .1
        \\ + made ship.gun 2 1.35 90 .4 at 96
        \\ + made ship.chain 260 60 at 60 v .22
        ,
    },
    .{
        .seconds = &.{1.57891},
        .line =
        \\fire3 db 7 glue .1 wide 1 = made ship.gun 1 1.7 0 .6
        \\ + made ship.gun 13 .36 340 .1 at 28 v .75
        \\ + made ship.gun 2 1.5 60 .7 at 210 v .9
        \\ + made ship.chain 330 90 at 60 v .25
        ,
    },
    .{
        .seconds = &.{ 0.93141, 0.28575, 0.28575 },
        .line =
        \\hit1 db -1.5 glue .1 wide .7 = made ship.crash .8 [170|60|60] 4 v 1
        \\ + 1=made ship.bite 1 .9 0 0 v .6
        \\ + made ship.chain [200|110|110] 70 v .4
        \\ + 1=made ship.jeer 2 240 .95 at 140 v .45
        ,
    },
    .{
        .seconds = &.{ 0.33759, 1.12550, 0.27734 },
        .line =
        \\hit2 db -0.5 glue .1 wide .85 = made ship.crash 1 [230|230|70] [6|6|4] v 1
        \\ + made ship.bite 2 1.1 80 [150|150|0] v .5
        \\ + made ship.chain [260|260|130] 80 v .4
        \\ + 2=made ship.jeer 5 250 .95 at 130 v .5
        ,
    },
    .{
        .seconds = &.{1.24328},
        .line =
        \\hit3 db 3.5 glue .1 wide 1 = made ship.crash 1.4 230 8 v .8
        \\ + made ship.bite 4 1.3 170 300 v 1.1
        \\ + made ship.jeer 6 260 1 at 200 v .36
        \\ + made ship.raah 6 380 2 .95 140 at 130 v .36
        ,
    },
});

test {
    _ = great_guns;
    _ = oak;
    _ = rigging;
    _ = sailors;
    _ = signals;
}
