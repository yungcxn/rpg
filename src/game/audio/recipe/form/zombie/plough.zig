//! the zombie's plough heard: he tears the ground open root by root, the wheat rattles in no wind

const machine = @import("engine:audio/made/machine.zig");
const roots = @import("plough/roots.zig");

// picked on the fourth page of 2026-12-31: what the roots held
pub const sounds = machine.sounds_with("root_plough", &roots.makers, &.{
    .{
        .seconds = &.{ 0.22191, 0.21997, 0.22156, 0.22166, 0.22209, 0.21984 },
        .line =
        \\taut db -12 glue 0 = made roots.swells .22 [70|60|50] [110|95|80] .1
        ,
    },
    .{
        .seconds = &.{ 0.24494, 0.31003, 0.34547, 0.25794, 0.29228, 0.33500 },
        .line =
        \\tear db -5.5 glue .1 = made roots.rips [.24|.27|.3] [110|125|140] [.4|.6|.8] [.5|.7|.9]
        ,
    },
    .{
        .seconds = &.{ 0.19450, 0.20313, 0.21688, 0.20281, 0.20934, 0.21834 },
        .line =
        \\hit db -4.5 glue .15 = made roots.clumps [.45|.6|.8] 8 .12
        ,
    },
    .{
        .seconds = &.{ 0.22331, 0.27353, 0.33088, 0.23816, 0.27319, 0.33281 },
        .line =
        \\stop db -8 glue .1 = made roots.clumps [.6|.8|1] [14|18|24] [.24|.28|.34]
        ,
    },
    .{
        .seconds = &.{ 0.27988, 0.27775, 0.25309, 0.28103, 0.27613, 0.27159 },
        .line =
        \\heave db -10 glue 0 = made roots.rips .26 [40|50|60] .2 [.6|.8|1]
        ,
    },
    .{
        .seconds = &.{ 0.20884, 0.22444, 0.24419, 0.20213, 0.21531, 0.23675 },
        .line =
        \\set db -9 glue .1 = made roots.clumps [.5|.65|.85] 10 .18
        ,
    },
    .{
        .line =
        \\hold pull until stop loop 2400 db -10 glue 0 = made roots.rips 0 [60|70|80] [.5|.7|.9]
        \\    [.6|.8|1]
        ,
    },
    .{
        .seconds = &.{ 0.17022, 0.16709 },
        .line =
        \\heel db -14 glue 0 = made roots.dry .18 60 1
        ,
    },
    .{
        .seconds = &.{ 0.20903, 0.21050, 0.21441, 0.20884, 0.20988, 0.21088 },
        .line =
        \\stamp db -5 glue .15 = made roots.clumps [.8|1|1.2] 5 .1
        ,
    },
    .{
        .seconds = &.{ 1.34966, 1.54634, 1.74341, 1.34763, 1.55591, 1.79338 },
        .line =
        \\wheat! db 3 glue .1 = made roots.shoots [.42|.46|.52] [90|130|180] [.7|.85|1]
        \\    [.3|.55|.85] [.24|.26|.3] [.7|.85|1]
        ,
    },
    .{
        .seconds = &.{ 0.22706, 0.25063, 0.25016, 0.23559, 0.25297, 0.23513 },
        .line =
        \\in db -10 glue 0 = made roots.dry .26 [140|170|200] 2
        ,
    },
    .{
        .seconds = &.{ 0.78084, 0.88594, 1.08131, 0.75419, 0.89869, 1.06372 },
        .line =
        \\straw db -13 glue 0 = made roots.dry [.8|.95|1.1] [70|60|50] 1.2
        ,
    },
    .{
        .seconds = &.{ 0.39963, 0.39944, 0.39928, 0.40000, 0.40600, 0.40344 },
        .line =
        \\press1 db -11 glue 0 = made roots.swells .4 [52|46|40] [70|62|54] .3
        ,
    },
    .{
        .seconds = &.{ 0.39994, 0.40681, 0.39978, 0.40088, 0.40566, 0.40116 },
        .line =
        \\press2 db -9 glue 0 = made roots.swells .4 [68|60|52] [95|84|74] .6
        ,
    },
    .{
        .seconds = &.{ 0.40750, 0.40697, 0.40747, 0.40756, 0.40197, 0.40228 },
        .line =
        \\press3 db -7 glue 0 = made roots.swells .4 [90|80|70] [135|120|105] 1
        ,
    },
    .{
        .seconds = &.{ 1.78081, 2.08775, 2.41100, 1.82228, 2.07891, 2.35972 },
        .line =
        \\burst! db 3 glue .1 = made roots.shoots [.55|.6|.68] [170|230|320] [.9|1.05|1.2]
        \\    [.4|.65|.95] [.28|.3|.34] [1|1.2|1.4]
        \\ + made roots.rips .3 180 .8 1 v .7
        ,
    },
});

test {
    _ = roots;
}
