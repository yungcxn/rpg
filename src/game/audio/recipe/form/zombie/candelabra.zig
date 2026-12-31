//! the zombie's candelabra heard: a candle clock, each blow cold iron, a silence, then a nail

const machine = @import("engine:audio/made/machine.zig");
const clock = @import("candelabra/clock.zig");

// picked on the fourth page of 2026-12-31: the nail falls
pub const sounds = machine.sounds_with("nail_candelabra", &clock.makers, &.{
    .{
        .seconds = &.{ 0.34706, 0.34703, 0.34709, 0.34509, 0.34509, 0.34516 },
        .line =
        \\lean db -12 glue 0 = made clock.ticks .36 9 16 [1350|1150|950]
        ,
    },
    .{
        .seconds = &.{ 0.21900, 0.21884, 0.21909, 0.21900, 0.21928, 0.21903 },
        .line =
        \\fall db -11 glue 0 = made clock.quivers .22 [150|125|100] [290|240|195]
        ,
    },
    .{
        .seconds = &.{ 0.95897, 1.24000, 1.41247, 0.99269, 1.25988, 1.36872 },
        .line =
        \\fell! db 2.5 glue .15 = made clock.stand [142|116|92] [.7|.85|1] [.6|.7|.85] .8 [3|5|7]
        \\ + made clock.nails [.5|.52|.56] [1|2|3] [0|.24|.4] [3300|2900|2500] [690|600|510] v .2
        ,
    },
    .{
        .seconds = &.{ 0.79656, 0.79656, 0.79488, 0.78925, 0.78925, 0.78966 },
        .line =
        \\roll db -8 glue 0 = made clock.grinds .75 [128|128|112] .3
        ,
    },
    .{
        .seconds = &.{ 0.22756, 0.22059 },
        .line =
        \\rolled db -9 glue .1 = made clock.stand 210 .4 .2 .3 2
        ,
    },
    .{
        .seconds = &.{ 0.34578, 0.34819, 0.34566, 0.34606, 0.34747, 0.34691 },
        .line =
        \\raise db -13 glue 0 = made clock.grinds .3 [240|205|170] .7
        ,
    },
    .{
        .seconds = &.{ 0.23641, 0.22878, 0.22913, 0.23694, 0.23753, 0.23681 },
        .line =
        \\stand db -9 glue .1 = made clock.stand [260|220|180] .3 .16 .5 2
        ,
    },
    .{
        .seconds = &.{ 0.11413, 0.11409, 0.11400, 0.11419, 0.11419, 0.11416 },
        .line =
        \\grip db -13 glue 0 = made clock.ticks .1 24 24 [1700|1500|1250]
        ,
    },
    .{
        .seconds = &.{ 0.54041, 0.54138, 0.57716, 0.54216, 0.54369, 0.57700 },
        .line =
        \\sweep db -5.5 glue 0 = made clock.quivers [.5|.54|.58] [230|195|160] [150|125|100] .45
        \\ + made clock.grinds .5 [170|145|118] .2 v .6
        ,
    },
    .{
        .seconds = &.{ 0.23700, 0.26184, 0.28600, 0.24450, 0.26203, 0.28622 },
        .line =
        \\hit db -4.5 glue .15 = made clock.stand [225|190|155] .6 [.22|.26|.3] .5 1
        ,
    },
    .{
        .seconds = &.{ 0.23038, 0.23603, 0.25297, 0.22991, 0.23613, 0.23606 },
        .line =
        \\lies db -9 glue .1 = made clock.stand [185|155|125] .4 .2 .5 [2|3|4]
        ,
    },
    .{
        .seconds = &.{ 0.10981, 0.11059, 0.10972, 0.10975, 0.10997, 0.11016 },
        .line =
        \\tear db -10 glue 0 = made clock.quivers .11 [160|135|110] [420|350|285] .95
        ,
    },
    .{
        .seconds = &.{ 1.39550, 1.54050, 1.72409, 1.31563, 1.50950, 1.66119 },
        .line =
        \\blaze! db 3 glue .15 = made clock.stand [120|98|78] 1 [.9|1.05|1.3] .7 [4|6|8]
        \\ + made clock.nails [.24|.24|.22] [4|7|11] [.6|.8|1] [3000|2700|2300] [640|560|470] v .26
        ,
    },
    .{
        .seconds = &.{ 0.63125, 0.62706, 0.63241, 0.60325, 0.60866, 0.60863 },
        .line =
        \\wax db -14 glue 0 = made clock.nails 0 1 0 [4300|3900|3400] 1300
        ,
    },
    .{
        .line =
        \\hold push until stop loop 2400 db -15 glue 0 = made clock.ticks 0 5 5 [1250|1080|900]
        ,
    },
    .{
        .seconds = &.{ 0.11122, 0.12156, 0.16869, 0.11394, 0.13116, 0.15819 },
        .line =
        \\run db -10 glue 0 = made clock.stand [420|360|300] .3 .1 0 [2|3|4]
        ,
    },
    .{
        .seconds = &.{ 0.10709, 0.10719, 0.10897, 0.10725, 0.10900, 0.10916 },
        .line =
        \\stop db -12 glue 0 = made clock.ticks .08 26 26 [1100|950|800]
        ,
    },
    .{
        .seconds = &.{ 0.54634, 0.54731, 0.54666, 0.54719, 0.54688, 0.54269 },
        .line =
        \\lift db -11 glue 0 = made clock.grinds .5 [190|160|132] .5
        ,
    },
    .{
        .seconds = &.{ 1.30819, 1.58731, 1.77731, 1.42216, 1.64197, 1.82438 },
        .line =
        \\ram! db 3 glue .15 = made clock.stand [98|80|64] 1 [.6|.7|.85] 1 [3|5|7]
        \\ + made clock.nails [.13|.12|.1] [9|14|20] [.75|.95|1.2] [2900|2500|2100] [560|480|400] v
        \\    .3
        ,
    },
    .{
        .seconds = &.{ 0.97422, 0.98981, 0.99834, 0.97428, 0.98978, 0.99822 },
        .line =
        \\draw db -11 glue 0 = made clock.intowax 1 [7|11|16] [2700|2400|2000]
        ,
    },
    .{
        .seconds = &.{ 0.81006, 0.96447, 1.18984, 0.81013, 0.96453, 1.18988 },
        .line =
        \\lit db -2.5 glue .05 = made clock.hour [262|220|175] [1.1|1.3|1.6] 1
        ,
    },
});

test {
    _ = clock;
}
