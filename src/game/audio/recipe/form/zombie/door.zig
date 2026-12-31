//! the zombie's rotten door heard: a lid that is not empty, what strikes it is answered from inside

const machine = @import("engine:audio/made/machine.zig");
const lid = @import("door/lid.zig");
const burial = @import("door/burial.zig");
const loam = @import("himself/loam.zig");

const makers = lid.makers ++ burial.makers ++ loam.makers;

// picked on the page of 2026-12-31: somebody knocks back
pub const sounds = machine.sounds_with("rotten_door", &makers, &.{
    .{
        .seconds = &.{ 0.20428, 0.22234, 0.25203, 0.20431, 0.22388, 0.25384 },
        .line =
        \\open db -11 glue 0 = made lid.nail [.18|.2|.23] 2 [1300|1080|880]
        ,
    },
    .{
        .seconds = &.{ 0.13706, 0.13706, 0.13706, 0.13638, 0.13638, 0.13638 },
        .line =
        \\fist db -13 glue 0 = made burial.swish .11 [1100|950|800] .8 .2 v .5
        \\ + made burial.pit .14 190 1 .5 .1
        ,
    },
    .{
        .seconds = &.{ 0.29759, 0.29997, 0.29844, 0.32663, 0.30744, 0.28875 },
        .line =
        \\hit db -3 glue .36 = made dead.sack [.45|.6|.8] .2 [.13|.16|.19]
        \\ + made lid.knuckles 1 .1 [300|250|208] .7 0
        ,
    },
    .{
        .seconds = &.{ 0.48428, 0.59309, 0.61088, 0.46566, 0.60709, 0.61928 },
        .line =
        \\shut db -6 glue .25 = made lid.knuckles 1 .1 [190|160|132] [.5|.7|.9] 0
        \\ + made lid.knuckles [1|2|2] .13 [230|195|160] .8 1 at [210|200|190] v .4
        ,
    },
    .{
        .line =
        \\hold push until shove loop 2300 db -14 glue 0 = made burial.drag 0 .6 4
        \\ + made burial.vermin 0 [4|5|7] [820|700|600] lp 1500 .7 v .8
        ,
    },
    .{
        .seconds = &.{ 0.47159, 0.56388, 0.60153, 0.46666, 0.54003, 0.56184 },
        .line =
        \\shove db -3 glue .36 = made lid.knuckles 1 .1 [150|126|104] 1 0
        \\ + made dead.sack [.5|.7|.9] .2 .18 v .5
        \\ + made lid.knuckles [1|2|3] .06 [205|172|142] .9 1 at 150 v .4
        ,
    },
    .{
        .seconds = &.{ 0.43709, 0.44428, 0.45566, 0.43878, 0.44488, 0.45294 },
        .line =
        \\lean db -10 glue 0 = made lid.nail [.24|.26|.28] 3 [900|750|610] v .7
        \\ + made burial.swish [.44|.45|.46] [560|480|400] .93 .2
        \\ + made burial.pit .44 [120|100|84] 0 .3 .1 v .6
        ,
    },
    .{
        .seconds = &.{ 0.69891, 0.87041, 1.01725, 0.70950, 0.89409, 1.04416 },
        .line =
        \\slam! db 3 glue .36 = made lid.knuckles 1 .1 [104|86|70] 1 0
        \\ + made burial.boom [.6|.8|1] [92|78|66] [.34|.44|.56] v .7
        \\ + made lid.knuckles [1|2|3] .15 [190|160|132] .9 1 at [420|430|440] v .32
        ,
    },
    .{
        .seconds = &.{ 0.41569, 0.42022, 0.41613, 0.41828, 0.42366, 0.40709 },
        .line =
        \\lift db -13 glue 0 = made lid.nail [.26|.28|.3] 3 [760|630|520]
        \\ + made lid.knuckles 1 .1 [200|170|140] .7 1 at 200 v .5
        ,
    },
    .{
        .seconds = &.{ 0.56894, 0.56750, 0.55566, 0.55606, 0.55784, 0.55803 },
        .line =
        \\knock1 db -4 glue .36 = made lid.knuckles 1 .1 [240|200|166] .8 0
        \\ + made lid.knuckles 1 .12 [205|172|142] .9 1 at 230 v .5
        ,
    },
    .{
        .seconds = &.{ 0.68619, 0.69069, 0.68131, 0.69684, 0.70381, 0.70278 },
        .line =
        \\knock2 db -4 glue .36 = made lid.knuckles 1 .1 [240|200|166] .8 0
        \\ + made lid.knuckles 2 .12 [205|172|142] .9 1 at 215 v .6
        ,
    },
    .{
        .seconds = &.{ 0.74556, 0.75681, 0.76288, 0.78975, 0.79559, 0.78738 },
        .line =
        \\knock3 db -3 glue .36 = made lid.knuckles 1 .1 [240|200|166] .8 0
        \\ + made lid.knuckles 3 .11 [205|172|142] .9 1 at 200 v .7
        ,
    },
    .{
        .seconds = &.{ 0.41025, 0.40819, 0.41044, 0.41003, 0.41463, 0.43291 },
        .line =
        \\press1 db -10 glue 0 = made lid.knuckles 2 .1 [215|180|148] .9 1
        ,
    },
    .{
        .seconds = &.{ 0.46009, 0.42494, 0.46238, 0.43959, 0.42388, 0.47344 },
        .line =
        \\press2 db -8 glue 0 = made lid.knuckles 3 .07 [225|188|155] .9 1
        ,
    },
    .{
        .seconds = &.{ 0.51938, 0.47166, 0.52606, 0.50838, 0.49350, 0.52647 },
        .line =
        \\press3 db -6 glue 0 = made lid.knuckles 5 .045 [235|196|162] .9 1
        ,
    },
    .{
        .seconds = &.{ 0.35466, 0.35669, 0.35822, 0.35541, 0.35622, 0.35953 },
        .line =
        \\jump db -10 glue 0 = made burial.pit [.34|.35|.36] [130|108|90] 0 .5 .1
        \\ + made burial.swish .36 620 .94 .2 v .8
        ,
    },
    .{
        .seconds = &.{ 0.59153, 0.78266, 1.08769, 0.59028, 0.78956, 1.08488 },
        .line =
        \\burst! db 2 glue .36 = made lid.knuckles [5|8|12] [.042|.036|.031] [215|180|148]
        \\    .8 0
        \\ + made burial.pit [.6|.8|1.1] [128|104|84] 1 .9 .4 v .8
        \\ + 2+made lid.knuckles 6 .05 [300|250|206] .6 0 at 60 v .6
        ,
    },
    .{
        .seconds = &.{ 0.58966, 0.61378, 0.61897, 0.61981, 0.62206, 0.62881 },
        .line =
        \\blow! db 1 glue .36 = made lid.knuckles 1 .1 [150|124|102] 1 0
        \\ + made lid.split .24 [260|215|175] .5 v .7
        \\ + made lid.knuckles 3 .06 [205|172|142] .9 1 at 170 v .5
        ,
    },
    .{
        .seconds = &.{ 0.80794, 0.96397, 1.09259, 0.83213, 0.94994, 1.10884 },
        .line =
        \\crush! db 2 glue .36 = made burial.boom .8 [96|84|72] [.28|.36|.46] v .8
        \\ + made lid.knuckles 1 .1 [118|98|80] 1 0 v .9
        \\ + made lid.knuckles [4|6|8] .07 [205|172|142] .9 1 at 300 v .4
        ,
    },
});

test {
    _ = lid;
    _ = burial;
}
