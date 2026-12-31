//! the zombie's old screen heard: dead stations, and a voice that counts on after the blow

const machine = @import("engine:audio/made/machine.zig");
const wireless = @import("telly/wireless.zig");

// picked on the third page of 2026-12-31: somebody is still sending
pub const sounds = machine.sounds_with("old_screen", &wireless.makers, &.{
    .{
        .seconds = &.{ 0.25875, 0.27869, 0.29894, 0.25875, 0.27828, 0.29931 },
        .line =
        \\swing1 db -11 glue 0 = made wireless.dial [.26|.28|.3] 2 .35
        ,
    },
    .{
        .seconds = &.{ 0.27869, 0.29875, 0.31838, 0.27834, 0.29863, 0.31884 },
        .line =
        \\swing2 db -10 glue 0 = made wireless.dial [.28|.3|.32] 3 .35
        ,
    },
    .{
        .seconds = &.{ 0.29884, 0.31806, 0.33850, 0.29863, 0.31834, 0.33847 },
        .line =
        \\swing3 db -9 glue 0 = made wireless.dial [.3|.32|.34] 5 .35
        ,
    },
    .{
        .seconds = &.{ 0.58278, 0.59678, 0.62303, 0.58419, 0.61125, 0.60928 },
        .line =
        \\hit1 db -5 glue .15 = made wireless.bursts [.13|.15|.17] 1 [.3|.42|.55] .16 [0|1|2]
        ,
    },
    .{
        .seconds = &.{ 0.63066, 0.63569, 0.65759, 0.63456, 0.64938, 0.66813 },
        .line =
        \\hit2 db -4.5 glue .15 = made wireless.bursts [.16|.18|.2] [1|2|2] [.45|.58|.7] .18 [0|1|2]
        ,
    },
    .{
        .seconds = &.{ 0.68269, 0.70563, 0.76150, 0.67950, 0.71425, 0.77113 },
        .line =
        \\hit3 db -3 glue .15 = made wireless.bursts [.2|.23|.27] [2|2|3] [.6|.75|.9] .2 [0|1|2]
        ,
    },
    .{
        .line =
        \\hold whirl until slow loop 2300 db -13 glue 0 = made wireless.dial 0 11 .3
        ,
    },
    .{
        .seconds = &.{ 0.15672, 0.16000, 0.15984, 0.14344, 0.14488, 0.14316 },
        .line =
        \\pass db -10 glue 0 = made wireless.says .22 1 [0|1|2] .35
        ,
    },
    .{
        .seconds = &.{ 0.33859, 0.37875, 0.41819, 0.33856, 0.37903, 0.41850 },
        .line =
        \\slow db -14 glue 0 = made wireless.dial [.34|.38|.42] [2|3|4] .5
        ,
    },
    .{
        .seconds = &.{ 0.44219, 0.44253, 0.43750, 0.44616, 0.44550, 0.44463 },
        .line =
        \\down db -12 glue .1 = made wireless.relay 420 .8
        \\ + made wireless.says .3 2 [0|1|2] .1 v .4 at 180
        ,
    },
    .{
        .seconds = &.{ 0.41825, 0.43866, 0.45878, 0.41813, 0.43781, 0.45766 },
        .line =
        \\heave db -11 glue 0 = made wireless.dial [.42|.44|.46] [6|7|8] .4
        ,
    },
    .{
        .seconds = &.{ 0.91456, 1.05778, 1.20272, 0.93497, 1.06119, 1.20116 },
        .line =
        \\slam! db 3 glue .2 = made wireless.bursts [.3|.36|.44] [3|4|6] [.8|.9|1] [.34|.4|.46]
        \\    [0|1|2]
        ,
    },
    .{
        .seconds = &.{ 0.18384, 0.19772, 0.21603, 0.14763, 0.16119, 0.16750 },
        .line =
        \\picture db -5 glue 0 = made wireless.says [.24|.26|.28] 1 [0|1|2] [.55|.7|.85] .25 .8
        ,
    },
    .{
        .seconds = &.{ 0.64366, 0.64416, 0.63831, 0.64725, 0.64859, 0.64506 },
        .line =
        \\set db -6.5 glue .15 = made wireless.bursts .1 1 .4 .24 [0|1|2]
        ,
    },
    .{
        .seconds = &.{ 0.72878, 0.72791, 0.72819, 0.71834, 0.72206, 0.72109 },
        .line =
        \\out1 db -11 glue 0 = made wireless.says [.8|.8|.8] 4 [0|1|2] .1 0 .15
        ,
    },
    .{
        .seconds = &.{ 0.70013, 0.69850, 0.69988, 0.70319, 0.70338, 0.70381 },
        .line =
        \\out2 db -8 glue 0 = made wireless.says .8 3 [0|1|2] .3 .15 .4
        ,
    },
    .{
        .seconds = &.{ 0.75709, 0.75894, 0.75584, 0.73503, 0.73588, 0.73019 },
        .line =
        \\out3 db -5 glue 0 = made wireless.says .9 2 [0|1|2] .6 .4 .75
        ,
    },
    .{
        .seconds = &.{ 0.11975, 0.11975, 0.11975, 0.11963, 0.11963, 0.11966 },
        .line =
        \\claw db -11 glue 0 = made wireless.pants .12 [0|1|2] .15
        ,
    },
    .{
        .seconds = &.{ 0.18922, 0.18847, 0.19275, 0.20278, 0.20128, 0.19913 },
        .line =
        \\take db -7 glue .1 = made wireless.says .26 1 [0|1|2] .75 .5 .7
        ,
    },
    .{
        .seconds = &.{ 0.38122, 0.49294, 0.65122, 0.48791, 0.62978, 0.82731 },
        .line =
        \\go! db 3 glue .15 = made wireless.says [.62|.8|1.05] 1 [0|1|2] [.85|.95|1] 0 1
        \\ + made wireless.bursts .1 [2|3|4] 1 .1 3 v .7
        ,
    },
    .{
        .seconds = &.{ 0.11953, 0.11953, 0.14975, 0.11950, 0.11950, 0.14981 },
        .line =
        \\step db -9 glue 0 = made wireless.pants [.12|.12|.15] [0|1|2] [.3|.4|.5]
        ,
    },
    .{
        .seconds = &.{ 0.12138, 0.12506, 0.15591, 0.13466, 0.15166, 0.18166 },
        .line =
        \\ran db -4 glue .1 = made wireless.says [.18|.2|.24] 1 [0|1|2] [.8|.9|1] .9
        \\ + made wireless.relay 240 1 v .5
        ,
    },
    .{
        .seconds = &.{ 0.37097, 0.40594, 0.44028, 0.38019, 0.41978, 0.45372 },
        .line =
        \\apart db -8 glue 0 = made wireless.says [.42|.46|.5] 3 [0|1|2] .4 .9 0
        ,
    },
    .{
        .seconds = &.{ 0.54872, 0.59834, 0.64856, 0.54853, 0.59850, 0.64878 },
        .line =
        \\home db -11 glue 0 = made wireless.dial [.55|.6|.65] 9 .4
        ,
    },
    .{
        .seconds = &.{ 0.49681, 0.49566, 0.49253, 0.48291, 0.48613, 0.48175 },
        .line =
        \\in db -6 glue .1 = made wireless.relay 520 .6
        \\ + made wireless.says .34 2 [0|1|2] .1 at 200 v .3
        ,
    },
});

test {
    _ = wireless;
}
