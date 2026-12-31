//! the zombie's box heard: it is a mouth, it opens, licks, bites, chews, and can not keep him

const machine = @import("engine:audio/made/machine.zig");
const gullet = @import("casket/gullet.zig");

// picked on the fourth page of 2026-12-31: it eats
pub const sounds = machine.sounds_with("hungry_box", &gullet.makers, &.{
    .{
        .seconds = &.{ 0.16241, 0.16244, 0.18731, 0.15931, 0.15975, 0.19700 },
        .line =
        \\open db -11 glue 0 = made gullet.lips [.14|.15|.17] [.5|.6|.7] [.5|.6|.7]
        ,
    },
    .{
        .seconds = &.{ 0.17000, 0.18344, 0.19950, 0.17000, 0.18000, 0.19994 },
        .line =
        \\reach db -11 glue 0 = made gullet.licks [.17|.18|.2] [.4|.5|.6] 1
        ,
    },
    .{
        .seconds = &.{ 0.16363, 0.16344, 0.16341, 0.16978, 0.16353, 0.16350 },
        .line =
        \\claw1 db -4.5 glue .15 = made gullet.teeth [4|5|6] [1500|1300|1100] .8 .35
        ,
    },
    .{
        .seconds = &.{ 0.16941, 0.16331, 0.15725, 0.16353, 0.16341, 0.15725 },
        .line =
        \\claw2 db -5 glue .15 = made gullet.teeth [4|5|6] [1700|1450|1250] .7 .3
        ,
    },
    .{
        .seconds = &.{ 0.16300, 0.15725, 0.16284, 0.16322, 0.16338, 0.15725 },
        .line =
        \\claw3 db -5 glue .15 = made gullet.teeth [4|5|6] [1350|1180|1000] .7 .3
        ,
    },
    .{
        .seconds = &.{ 0.16294, 0.16366, 0.15728, 0.16925, 0.16356, 0.15728 },
        .line =
        \\claw4 db -5 glue .15 = made gullet.teeth [4|5|6] [1600|1400|1180] .7 .3
        ,
    },
    .{
        .seconds = &.{ 0.17003, 0.20200, 0.25078, 0.17588, 0.19638, 0.26316 },
        .line =
        \\shut db -7 glue .1 = made gullet.teeth [5|6|8] [1050|900|760] .8 .6 [1|2|3]
        ,
    },
    .{
        .line =
        \\hold drag until rest loop 2400 db -14 glue 0 = made gullet.belly 0 [190|160|130]
        \\    [.3|.5|.7]
        ,
    },
    .{
        .seconds = &.{ 0.29969, 0.30266, 0.30381, 0.30316, 0.30269, 0.30453 },
        .line =
        \\rest db -15 glue 0 = made gullet.belly .3 [170|140|115] .3
        ,
    },
    .{
        .seconds = &.{ 0.13822, 0.13822, 0.13819, 0.13106, 0.13066, 0.13066 },
        .line =
        \\grip db -7 glue .1 = made gullet.teeth 3 [1700|1500|1300] .6 .1
        \\ + made gullet.licks .12 .8 0 v .6
        ,
    },
    .{
        .seconds = &.{ 0.26000, 0.27834, 0.29666, 0.26000, 0.28000, 0.29928 },
        .line =
        \\draw db -10 glue 0 = made gullet.licks [.26|.28|.3] [.7|.85|1] 0
        ,
    },
    .{
        .seconds = &.{ 0.31781, 0.31688, 0.31750, 0.31775, 0.31691, 0.31747 },
        .line =
        \\in db -8 glue .1 = made gullet.downs [.9|1.1|1.35]
        ,
    },
    .{
        .seconds = &.{ 0.23197, 0.21819, 0.28841, 0.21541, 0.24966, 0.27175 },
        .line =
        \\bite1 db -5.5 glue .15 = made gullet.chews [.6|.7|.8] 1 .2 [.2|.22|.25]
        ,
    },
    .{
        .seconds = &.{ 0.26009, 0.29278, 0.29378, 0.23734, 0.28569, 0.32881 },
        .line =
        \\bite2 db -5 glue .15 = made gullet.chews [.7|.8|.9] .8 .45 [.21|.24|.27]
        ,
    },
    .{
        .seconds = &.{ 0.22472, 0.25653, 0.33772, 0.25491, 0.30419, 0.32103 },
        .line =
        \\bite3 db -4.5 glue .15 = made gullet.chews [.8|.9|1] .6 .7 [.22|.26|.29]
        ,
    },
    .{
        .seconds = &.{ 0.26678, 0.30719, 0.32575, 0.29194, 0.32550, 0.32463 },
        .line =
        \\bite4 db -4 glue .15 = made gullet.chews [.9|1|1.1] .45 1 [.24|.28|.32]
        ,
    },
    .{
        .seconds = &.{ 1.02538, 1.10559, 1.26222, 1.03625, 1.10659, 1.29313 },
        .line =
        \\spit! db 4 glue .15 = made gullet.retch [.46|.54|.66] [1|1.2|1.45] [.7|.85|1]
        \\    [.34|.36|.4] 2
        ,
    },
});

test {
    _ = gullet;
}
