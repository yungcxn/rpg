//! the zombie's shovel heard: where he digs somebody below still rings, wilder the more he lifts

const machine = @import("engine:audio/made/machine.zig");
const coffin = @import("shovel/coffin.zig");

// picked on the second page of 2026-12-31: buried alive
pub const sounds = machine.sounds_with("grave_shovel", &coffin.makers, &.{
    .{
        .seconds = &.{ 0.58131, 0.55244, 0.54366, 0.58134, 0.56353, 0.54900 },
        .line =
        \\dig db -6 glue .1 = made coffin.turned [.12|.13|.14] [1500|1300|1100]
        \\ + made coffin.toll [1080|900|760] 1 .16 .5 .75 .5 at 190 v .4
        ,
    },
    .{
        .seconds = &.{ 0.55600, 0.62188, 0.52456, 0.56141, 0.61078, 0.52450 },
        .line =
        \\hit1 db -3 glue .2 = made coffin.tamp [.4|.55|.7] [.15|.17|.19]
        \\ + made coffin.toll [1080|900|760] 1 .16 .6 .5 .5 at 150 v .4
        ,
    },
    .{
        .seconds = &.{ 0.78831, 0.85419, 0.77000, 0.79094, 0.85422, 0.83903 },
        .line =
        \\hit2 db -2 glue .2 = made coffin.tamp [.55|.7|.85] [.17|.19|.21]
        \\ + made coffin.toll [1080|900|760] 3 .13 .6 .45 .5 at 140 v .5
        ,
    },
    .{
        .seconds = &.{ 0.95384, 1.04494, 1.20500, 0.93375, 1.06588, 1.19547 },
        .line =
        \\hit3 db 0 glue .2 = made coffin.tamp [.7|.85|1] [.2|.22|.25]
        \\ + made coffin.toll [1080|900|760] [5|6|7] .09 .7 .4 .6 at 130 v .6
        ,
    },
    .{
        .seconds = &.{ 0.31647, 0.34081, 0.34097, 0.30638, 0.33263, 0.32550 },
        .line =
        \\swing db -10 glue 0 = made coffin.turned .2 [1000|860|730]
        \\ + made coffin.toll [1080|900|760] 3 .06 .3 .4 .6 v .4
        ,
    },
    .{
        .seconds = &.{ 1.15078, 1.41506, 1.61553, 1.15075, 1.44022, 1.62850 },
        .line =
        \\fling! db 2 glue .15 = made coffin.tamp 1 .26
        \\ + made coffin.toll [1080|900|760] [7|9|11] [.075|.07|.065] [.9|1.1|1.3] .1 .7 at 60 v .8
        ,
    },
    .{
        .seconds = &.{ 0.07984, 0.07984, 0.08066, 0.08013, 0.07947, 0.07972 },
        .line =
        \\scoop db -10 glue 0 = made coffin.turned .08 [1600|1380|1170]
        ,
    },
    .{
        .seconds = &.{ 0.27428, 0.28959, 0.29631, 0.27431, 0.29631, 0.30931 },
        .line =
        \\toss db -5 glue .15 = made coffin.tamp [.4|.5|.6] .14
        \\ + made coffin.toll [1080|900|760] 1 .1 .35 .3 .6 at 40 v .5
        ,
    },
    .{
        .seconds = &.{ 0.57503, 0.58988, 0.59847, 0.55716, 0.56750, 0.57813 },
        .line =
        \\round1 db -9 glue 0 = made coffin.toll [1080|900|760] 3 .13 .4 .6 .5
        ,
    },
    .{
        .seconds = &.{ 0.53603, 0.56081, 0.54850, 0.54059, 0.54931, 0.53247 },
        .line =
        \\round2 db -7 glue 0 = made coffin.toll [1080|900|760] 4 .095 .4 .45 .6
        ,
    },
    .{
        .seconds = &.{ 0.55738, 0.58094, 0.59366, 0.57231, 0.57828, 0.57319 },
        .line =
        \\round3 db -5 glue 0 = made coffin.toll [1080|900|760] 6 .062 .4 .3 .7
        ,
    },
    .{
        .seconds = &.{ 0.33841, 0.33850, 0.33850, 0.33834, 0.33838, 0.33834 },
        .line =
        \\feed db -8 glue 0 = made coffin.turned .34 [900|770|660]
        ,
    },
    .{
        .seconds = &.{ 0.19175, 0.25447, 0.33756, 0.19181, 0.25909, 0.33722 },
        .line =
        \\plant! db 0 glue .2 = made coffin.tamp [.7|.85|1] [.24|.32|.42]
        \\ + made coffin.turned [.1|.14|.2] [900|700|540] v .5
        ,
    },
    .{
        .seconds = &.{ 0.60788, 0.63366, 0.68156, 0.60669, 0.63322, 0.70494 },
        .line =
        \\swell db -9 glue 0 = made coffin.toll [1080|900|760] [5|6|7] [.1|.085|.075] .3 .95 .7
        ,
    },
    .{
        .seconds = &.{ 1.43972, 1.95797, 2.57250, 1.54503, 2.05378, 2.63278 },
        .line =
        \\hill! db 4 glue .15 = made coffin.tamp 1 [.36|.42|.5]
        \\ + made coffin.toll [1080|900|760] [5|8|12] .1 [1.2|1.5|1.8] 0 .4 at 50 v .8
        \\ + made coffin.toll [360|300|253] 1 .2 [1.6|2|2.4] 0 .3 at 50 v .8
        ,
    },
    .{
        .seconds = &.{ 0.34116, 0.58494, 0.70081, 0.36572, 0.56947, 0.70075 },
        .line =
        \\block db -4 glue .2 = made coffin.toll [1080|900|760] 1 .1 [.5|.7|.9] .1 .7
        \\ + made coffin.tamp .3 .1 v .5
        ,
    },
    .{
        .seconds = &.{0.98319},
        .line =
        \\boards! db 1 glue .2 = made coffin.tamp 1 .3
        \\ + made coffin.toll 900 5 .08 .8 .2 .7 at 80 v .6
        ,
    },
    .{
        .seconds = &.{1.29009},
        .line =
        \\skulls! db 1 glue .2 = made coffin.toll 760 9 .07 1 0 .7 v .8
        \\ + made coffin.toll 253 1 .1 1.4 0 .3
        ,
    },
    .{
        .seconds = &.{ 1.13609, 1.18903, 1.10609, 1.18606, 1.22969, 1.15778 },
        .line =
        \\sink db -12 glue 0 = made coffin.toll [1080|900|760] 3 .36 .5 .9 .5
        ,
    },
});

test {
    _ = coffin;
}
