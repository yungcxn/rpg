//! the hedge of dead arms heard: the drowned below it murmur, roar at a man, and hail the pirate

const machine = @import("engine:audio/made/machine.zig");
const sailors = @import("captain/sailors.zig");
const tentacle = @import("captain/tentacle.zig");
const buried = @import("hedge/buried.zig");
const dead_hands = @import("hedge/dead_hands.zig");
const sod = @import("hedge/sod.zig");
const black_water = @import("himself/black_water.zig");
const himself_breath = @import("himself/breath.zig");

const makers = buried.makers ++ dead_hands.makers ++ sod.makers ++
    black_water.makers ++ himself_breath.makers ++ sailors.makers ++ tentacle.makers;

pub const sounds = machine.sounds_with("hedge", &makers, &.{
    .{
        .line =
        \\hold idle until wakes,end loop 4100 db -18 glue 0 wide .9 = made gate.buried
        \\    0 1.7 112 560
        ,
    },
    .{
        .seconds = &.{0.41956},
        .line =
        \\wakes db -12 glue 0 wide .9 = made gate.buried 420 9 128 720
        ,
    },
    .{
        .seconds = &.{0.07734},
        .line =
        \\lunges db -7 glue 0 wide .8 = made ship.gasp 7 75 lp 2600 .7
        ,
    },
    .{
        .seconds = &.{0.29200},
        .line =
        \\snatch! db 3 glue 0 wide .8 = made ship.raah 7 165 3 .36 14 1900
        \\ + made gate.clutch 5 40 190 v .7
        ,
    },
    .{
        .seconds = &.{0.13844},
        .line =
        \\holds db -11 glue 0 wide .5 = made morph.stifled 128 .12 1
        ,
    },
    .{
        .seconds = &.{0.21325},
        .line =
        \\throws db -7 glue 0 wide .8 = made ship.hah 5 185 3 .55 25 1900
        \\ + made morph.coat .09 1.1 v .7
        ,
    },
    .{
        .seconds = &.{0.16509},
        .line =
        \\lands db -5 glue 0 wide .5 = made deep.flesh .3 .03 150 .5
        \\ + made morph.crumbs .1 .5 v .5
        ,
    },
    .{
        .seconds = &.{0.51869},
        .line =
        \\shuts db -13 glue 0 wide .9 = made gate.buried 520 6 104 520
        ,
    },
    .{
        .seconds = &.{0.10316},
        .line =
        \\feels1 db -17 glue 0 wide .2 = made morph.leather .1 300 50
        ,
    },
    .{
        .seconds = &.{0.16959},
        .line =
        \\feels2 db -14 glue 0 wide .4 = made ship.gasp 2 160 lp 1500 .7
        \\ + made morph.leather .08 330 50 v .5
        ,
    },
    .{
        .seconds = &.{0.15844},
        .line =
        \\stiff db -13 glue 0 wide .9 = made morph.crumbs .07 .7
        ,
    },
    .{
        .seconds = &.{0.21163},
        .line =
        \\climbs db -9 glue 0 wide .4 = made morph.turf 170 60 4
        \\ + made morph.seep .12 .5 v .4
        ,
    },
    .{
        .seconds = &.{0.43894},
        .line =
        \\salute db -2 glue 0 wide .7 = made ship.aye 9 98 3 1.1 35 1700
        ,
    },
    .{
        .seconds = &.{0.71584},
        .line =
        \\folds db -12 glue 0 wide .9 = made ship.moan 6 88 3 .8 120 800
        ,
    },
    .{
        .seconds = &.{0.21553},
        .line =
        \\lies db -15 glue 0 wide .9 = made morph.crumbs .16 0
        ,
    },
    .{
        .seconds = &.{0.69725},
        .line =
        \\closes db -10 glue 0 wide .9 = made gate.buried 700 8 122 640
        \\ + made gate.roots 260 5 220 v .5
        ,
    },
    .{
        .seconds = &.{0.30484},
        .line =
        \\sinks db -13 glue 0 wide .4 = made morph.glug 3 .2 150 210
        ,
    },
    .{
        .seconds = &.{0.13006},
        .line =
        \\pulls db -10 glue 0 wide .3 = made morph.stifled 175 .12 .9
        ,
    },
});

test {
    _ = buried;
    _ = dead_hands;
    _ = sod;
    _ = @import("hedge/knocks.zig");
}
