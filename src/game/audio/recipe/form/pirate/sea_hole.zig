//! a ball falls on water, heard: the hole stands open, claps shut, whips up a jet, its drop is back

const machine = @import("engine:audio/made/machine.zig");
const sea = @import("captain/sea.zig");
const open_sea = @import("sea_hole/open_sea.zig");

pub const sounds = machine.sounds_with("pirate_hole", &(open_sea.makers ++ sea.makers), &.{
    // a gun's ball: three of a salvo, each wider and darker
    .{
        .seconds = &.{0.47394},
        .line =
        \\bowl db -5.5 glue .1 wide .5 = made splash.bowl 178 .462 .07 .22
        ,
    },
    .{
        .seconds = &.{0.47647},
        .line =
        \\bowl2 db -5 glue .1 wide .5 = made splash.bowl 128 .462 .13 .45
        \\ + made deep.water .3 .3 .5 0 at 60 v .28
        ,
    },
    .{
        .seconds = &.{0.47516},
        .line =
        \\bowl3 db -4 glue .1 wide .6 = made splash.bowl 92 .462 .2 .75
        ,
    },
    .{
        .seconds = &.{0.43628},
        .line =
        \\slam db -1 glue 0 wide .5 = made splash.slam .6 150 .4
        ,
    },
    .{
        .seconds = &.{0.43966},
        .line =
        \\slam2 db -0.5 glue 0 wide .5 = made splash.slam .8 121 .6
        \\ + made splash.slam .3 190 .3 at 46 v .45
        ,
    },
    .{
        .seconds = &.{0.55197},
        .line =
        \\slam3 db 3 glue 0 wide .7 room .5 .08 1400 = made splash.slam 1 98 .8
        ,
    },
    .{
        .seconds = &.{0.28834},
        .line =
        \\jet db -8 glue .1 wide .3 = made splash.needle 2500 .3 52
        ,
    },
    .{
        .seconds = &.{0.35484},
        .line =
        \\jet2 db -7.5 glue .1 wide .3 = made splash.needle 2000 .38 38
        ,
    },
    .{
        .seconds = &.{0.47391},
        .line =
        \\jet3 db -7 glue .1 wide .3 = made splash.needle 1600 .5 30
        ,
    },
    .{
        .seconds = &.{0.22913},
        .line =
        \\drop db -11 glue 0 wide .3 = made splash.plop 360 .5
        ,
    },
    .{
        .seconds = &.{0.24225},
        .line =
        \\drop2 db -11.5 glue 0 wide .3 = made splash.plop 290 .7
        ,
    },
    .{
        .seconds = &.{0.24147},
        .line =
        \\drop3 db -10.5 glue 0 wide .3 = made splash.plop 235 1
        ,
    },
    // a small ball, a cup of a hole
    .{
        .seconds = &.{0.34191},
        .line =
        \\small_bowl db -7 glue .1 wide .3 = made splash.bowl 260 .33 .07 .3
        ,
    },
    .{
        .seconds = &.{0.30591},
        .line =
        \\small_slam db -2 glue 0 wide .3 = made splash.slam .15 270 .3
        ,
    },
    .{
        .seconds = &.{0.22463},
        .line =
        \\small_jet db -9 glue .1 wide .2 = made splash.needle 3000 .24 60
        ,
    },
    .{
        .seconds = &.{0.23763},
        .line =
        \\small_drop db -13 glue 0 wide .2 = made splash.plop 470 .2
        ,
    },
});

test {
    _ = open_sea;
}
