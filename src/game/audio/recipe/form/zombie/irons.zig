//! the zombie's irons heard: the prison they were torn from comes along, each blow a cell door

const machine = @import("engine:audio/made/machine.zig");
const gaol = @import("irons/gaol.zig");

// picked on the third page of 2026-12-31: the prison comes along
pub const sounds = machine.sounds_with("wall_irons", &gaol.makers, &.{
    .{
        .seconds = &.{ 0.60269, 0.61606, 0.65681, 0.60272, 0.61616, 0.65681 },
        .line =
        \\jerk1 db -8 glue 0 = made gaol.bolt [.09|.1|.12] [760|620|500] .8 .3
        ,
    },
    .{
        .seconds = &.{ 0.65044, 0.65175, 0.65788, 0.64275, 0.65175, 0.65788 },
        .line =
        \\jerk2 db -7 glue 0 = made gaol.bolt [.1|.12|.14] [720|580|470] .9 .4
        ,
    },
    .{
        .seconds = &.{ 0.64950, 0.68284, 0.70434, 0.64691, 0.67944, 0.70434 },
        .line =
        \\jerk3 db -6 glue 0 = made gaol.bolt [.12|.14|.16] [680|550|440] 1 .5
        ,
    },
    .{
        .seconds = &.{ 0.59759, 0.60347, 0.65147, 0.60303, 0.62728, 0.63856 },
        .line =
        \\hit1 db -5 glue .2 = made gaol.gate [250|205|165] [.3|.36|.44] .4 .34 .5
        ,
    },
    .{
        .seconds = &.{ 0.80925, 0.84875, 0.89806, 0.79734, 0.82759, 0.85206 },
        .line =
        \\hit2 db -3.5 glue .2 = made gaol.gate [225|185|150] [.4|.48|.58] .6 .42 .7
        ,
    },
    .{
        .seconds = &.{ 1.01700, 1.07856, 1.09541, 1.04022, 1.07297, 1.06928 },
        .line =
        \\hit3 db -2.5 glue .2 = made gaol.gate [205|168|136] [.5|.6|.74] .8 .5 .95
        ,
    },
    .{
        .line =
        \\hold run until stop loop 2400 db -11 glue 0 = made gaol.warder 0 [2|1.7|1.45]
        \\    [2700|2300|1900] [.4|.5|.6]
        ,
    },
    .{
        .seconds = &.{ 0.61234, 0.61094, 0.62816, 0.61234, 0.61097, 0.62825 },
        .line =
        \\stop db -7 glue 0 = made gaol.bolt .07 [560|460|370] 1 .6
        ,
    },
    .{
        .seconds = &.{ 0.75438, 0.77053, 0.79113, 0.75775, 0.77063, 0.79253 },
        .line =
        \\heave db -11 glue 0 = made gaol.bolt [.22|.24|.26] [540|440|350] .3 .3
        ,
    },
    .{
        .seconds = &.{ 1.86894, 2.42463, 3.02131, 1.84897, 2.36563, 2.99681 },
        .line =
        \\slam! db 3 glue .2 = made gaol.gate [170|140|112] [.6|.8|1] 1 .5 1.1
        \\ + made gaol.doors [2|4|7] [.9|1.4|2] [190|160|130] .36 v [.4|.5|.6]
        ,
    },
    .{
        .line =
        \\hold whirl until fly loop 2400 db -11 glue 0 = made gaol.warder 0 [3.3|2.9|2.5]
        \\    [2700|2300|1900] .8
        ,
    },
    .{
        .seconds = &.{ 0.70766, 0.70947, 0.74459, 0.71209, 0.70691, 0.74125 },
        .line =
        \\fly db -7 glue 0 = made gaol.bolt [.16|.18|.2] [820|680|540] .7 .5
        ,
    },
    .{
        .seconds = &.{ 2.05034, 2.48669, 3.21966, 2.01019, 2.51822, 3.23253 },
        .line =
        \\land! db 3 glue .2 = made gaol.gate [160|130|104] [.7|.9|1.1] 1 .5 1.1
        \\ + made gaol.doors [3|5|9] [1|1.5|2.2] [190|160|130] .32 v [.4|.5|.6]
        ,
    },
    .{
        .seconds = &.{ 0.84219, 0.84575, 0.82250, 0.84231, 0.85075, 0.82431 },
        .line =
        \\along db -8 glue .1 = made gaol.bolt .3 [430|360|290] .4 .3
        ,
    },
    .{
        .seconds = &.{ 0.61225, 0.60925 },
        .line =
        \\calm db -12 glue 0 = made gaol.bolt .08 600 .5 .3
        ,
    },
    .{
        .seconds = &.{ 0.59400, 0.58975, 0.57044, 0.59891, 0.59397, 0.57816 },
        .line =
        \\drop db -6 glue .2 = made gaol.gate [250|205|165] .3 .5 .3 .5
        ,
    },
});

test {
    _ = gaol;
}
