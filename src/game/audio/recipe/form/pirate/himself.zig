//! the pirate himself heard: his change and dash through black water, his tread, his silver

const machine = @import("engine:audio/made/machine.zig");
const sea = @import("captain/sea.zig");
const tentacle = @import("captain/tentacle.zig");
const black_water = @import("himself/black_water.zig");
const himself_breath = @import("himself/breath.zig");
const dead_weight = @import("himself/dead_weight.zig");
const himself_drawn = @import("himself/drawn.zig");
const himself_grit = @import("himself/grit.zig");
const himself_shadow = @import("himself/shadow.zig");

const makers = black_water.makers ++ himself_breath.makers ++ himself_shadow.makers ++ sea.makers ++
    tentacle.makers;

pub const sounds = machine.sounds_with("pirate", &makers, &.{
    // the change: a man goes under
    .{
        .seconds = &.{0.23981},
        .line =
        \\well db -14 glue 0 wide .7 = made morph.seep .19 .7
        ,
    },
    .{
        .seconds = &.{0.09681},
        .line =
        \\falls db -12 glue 0 wide .2 = made ship.gasp 1 95 v .9
        ,
    },
    .{
        .seconds = &.{0.35791},
        .line =
        \\plunge db -2 glue 0 wide .7 = made morph.plunge .38 430
        ,
    },
    .{
        .seconds = &.{0.15775},
        .line =
        \\hand db -9 glue 0 = made deep.water .2 .16 .4 .8 v .8
        \\ + made morph.drip 2 .09 1500 at 60 v .3
        ,
    },
    .{
        .seconds = &.{0.18719},
        .line =
        \\slips db -14 glue 0 = made morph.bubble 60 330 v .6
        \\ + made morph.seep .09 .3 v .4
        ,
    },
    .{
        .seconds = &.{0.18238},
        .line =
        \\bubble db -9 glue 0 wide .15 = made morph.bubble 33 285
        ,
    },
    .{
        .seconds = &.{0.07653},
        .line =
        \\hat db -23 glue 0 wide .5 = made morph.seep .03 .6 v .5
        \\ + made morph.drip 1 .02 900 v .6
        ,
    },
    // the pirate comes up through him
    .{
        .seconds = &.{0.98831},
        .line =
        \\rises! db 3 glue 0 wide .9 = made morph.surface .36 1
        \\ + made morph.lungs .42 .2 215 .6 at 265 v .5
        \\ + made morph.pour .9 1 at 200 v .26
        ,
    },
    .{
        .seconds = &.{ 0.14688, 0.14741 },
        .line =
        \\boot1 db -13 glue 0 = made deep.water .35 .15 .1 1 lp 1500 .7 v .9
        ,
    },
    .{
        .seconds = &.{ 0.18647, 0.18666 },
        .line =
        \\boot2 db -12 glue 0 = made deep.water .5 .19 .2 1 lp 1300 .7 v .9
        ,
    },
    .{
        .seconds = &.{0.41050},
        .line =
        \\drips db -15 glue 0 wide .8 = made morph.drip 5 .5 1250
        ,
    },
    .{
        .seconds = &.{0.21594},
        .line =
        \\drains db -14 glue 0 wide .5 = made morph.seep .16 .9 rev
        ,
    },
    // back: he drowns, the water throws the man out
    .{
        .seconds = &.{0.13631},
        .line =
        \\brim db -17 glue 0 wide .2 = made morph.leather .13 420 60
        ,
    },
    .{
        .seconds = &.{0.12984},
        .line =
        \\wells db -14 glue 0 wide .7 = made morph.seep .1 1
        ,
    },
    .{
        .seconds = &.{0.31909},
        .line =
        \\sinks db -8 glue 0 wide .6 = made morph.glug 3 .24 168 236
        ,
    },
    .{
        .seconds = &.{0.16641},
        .line =
        \\pulled db -8 glue 0 wide .4 = made morph.bubble 8 210
        ,
    },
    .{
        .seconds = &.{0.37416},
        .line =
        \\spat db -1 glue 0 wide .85 = made morph.spew .03 .36
        ,
    },
    .{
        .seconds = &.{0.16478},
        .line =
        \\lands db -6 glue 0 = made deep.flesh .3 .03 170 .5 v .7
        \\ + made deep.water .4 .16 .5 1 v .7
        ,
    },
    .{
        .seconds = &.{0.15409},
        .line =
        \\cough1 db -4 glue 0 wide .15 = made morph.cough 205 .16 1 .5
        ,
    },
    .{
        .seconds = &.{0.09822},
        .line =
        \\cough2 db -5 glue 0 wide .15 = made morph.cough 255 .1 1 .1
        ,
    },
    .{
        .seconds = &.{0.40984},
        .line =
        \\cough3 db -8 glue 0 wide .15 = made morph.cough 185 .24 .4 .8
        \\ + made ship.gasp 1 150 at 260 v .35
        ,
    },
    .{
        .seconds = &.{0.28272},
        .line =
        \\sheds db -17 glue 0 wide .8 = made morph.drip 4 .3 1500
        ,
    },
    // the dash; it comes again at once, so each has a second take
    .{
        .seconds = &.{ 0.29616, 0.29372 },
        .line =
        \\sink db -5.5 glue .1 wide .5 = made dash.plunge 150 .3
        ,
    },
    .{
        .seconds = &.{ 0.29981, 0.29959 },
        .line =
        \\glide db -13 glue 0 wide .9 = made dash.drowned .3 420
        ,
    },
    .{
        .seconds = &.{ 0.40109, 0.41850 },
        .line =
        \\up! db -1 glue .1 wide .9 = made dash.surface .42 .8
        ,
    },
    .{
        .seconds = &.{ 0.25322, 0.25478 },
        .line =
        \\sink2 db -6.5 glue .1 wide .5 = made dash.plunge 182 .26
        ,
    },
    .{
        .seconds = &.{ 0.28947, 0.28975 },
        .line =
        \\glide2 db -14 glue 0 wide .9 = made dash.drowned .29 640
        ,
    },
    .{
        .seconds = &.{ 0.34763, 0.33875 },
        .line =
        \\up2 db -3 glue .1 wide .9 = made dash.surface .36 .5
        ,
    },
}) ++ machine.sounds_with("pirate_walk", &dead_weight.makers, &.{
    // his tread, and the silver out of his coat
    .{
        .seconds = &.{ 0.11672, 0.11603 },
        .line =
        \\boot1 db -8 glue 0 wide .3 = made tread.trudge 90 0
        ,
    },
    .{
        .seconds = &.{ 0.12097, 0.11244 },
        .line =
        \\boot2 db -8.6 glue 0 wide .3 = made tread.trudge 95 0
        ,
    },
    .{
        .seconds = &.{ 0.07906, 0.08519 },
        .line =
        \\run1 db -7 glue 0 wide .3 = made tread.trudge 102 1
        ,
    },
    .{
        .seconds = &.{ 0.08003, 0.08253 },
        .line =
        \\run2 db -7.6 glue 0 wide .3 = made tread.trudge 108 1
        ,
    },
    .{
        .seconds = &.{ 0.29109, 0.29119 },
        .line =
        \\fall1 db -9 glue 0 wide .5 = made tread.fall 1700 .1 .165
        ,
    },
    .{
        .seconds = &.{ 0.29250, 0.29175 },
        .line =
        \\fall2 db -9 glue 0 wide .5 = made tread.fall 1800 .1 .165
        ,
    },
    .{
        .seconds = &.{0.12375},
        .line =
        \\tip db -18 glue 0 wide .5 = made tread.tip 1700 .12
        ,
    },
    .{
        .seconds = &.{0.23634},
        .line =
        \\fetch db -13 glue 0 wide .5 = made tread.fetch 1600
        ,
    },
    .{
        .seconds = &.{0.63894},
        .line =
        \\whirl db -11 glue 0 wide .6 = made tread.whirl 1500 .1 .42 7.6
        ,
    },
});

test {
    _ = black_water;
    _ = himself_breath;
    _ = dead_weight;
    _ = himself_drawn;
    _ = himself_grit;
    _ = himself_shadow;
}
