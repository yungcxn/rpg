//! the zombie's sword heard: drawn out of him as out of a sheath, longer with every blow, it rings

const machine = @import("engine:audio/made/machine.zig");
const sheath = @import("sword/sheath.zig");

// picked on the second page of 2026-12-31: drawn
pub const sounds = machine.sounds_with("sunk_sword", &sheath.makers, &.{
    .{
        .seconds = &.{ 0.42538, 0.53328, 0.63053, 0.43253, 0.54484, 0.64131 },
        .line =
        \\drive1 db -4 glue .1 = made sheath.draw [.13|.15|.17] [1440|1230|1050] [.4|.5|.6] .3 1
        ,
    },
    .{
        .seconds = &.{ 0.64606, 0.78322, 0.94497, 0.63975, 0.77688, 0.88909 },
        .line =
        \\drive2 db -3 glue .1 = made sheath.draw [.2|.23|.26] [1350|1150|980] [.6|.7|.85] .4 1
        ,
    },
    .{
        .seconds = &.{ 0.84884, 1.12656, 1.31428, 0.92394, 1.17506, 1.36547 },
        .line =
        \\drive3 db -2 glue .1 = made sheath.draw [.29|.33|.38] [1270|1070|900] [.8|1|1.2] .5 1
        ,
    },
    .{
        .seconds = &.{ 0.17800, 0.22788, 0.29584, 0.17728, 0.21700, 0.27509 },
        .line =
        \\thrust db -12 glue 0 = made sheath.draw [.09|.1|.11] [1800|1440|1150]
        \\    [.12|.17|.24] .2 .3
        ,
    },
    .{
        .seconds = &.{ 0.23397, 0.32275, 0.40684, 0.23394, 0.32272, 0.43300 },
        .line =
        \\hit1 db -3 glue .15 = made sheath.slice [.08|.1|.12] [1440|1150|920]
        \\    [.34|.44|.56] [.4|.6|.85]
        ,
    },
    .{
        .seconds = &.{ 0.39459, 0.51228, 0.65472, 0.39150, 0.49550, 0.65469 },
        .line =
        \\hit2 db -1 glue .15 = made sheath.slice [.12|.15|.18] [1150|930|740]
        \\    [.5|.65|.85] [.7|.85|1]
        ,
    },
    .{
        .seconds = &.{ 0.35603, 0.36231, 0.37272, 0.35353, 0.36131, 0.37619 },
        .line =
        \\rip db -8 glue 0 = made sheath.draw [.14|.15|.16] [1520|1310|1110] .3 .3 1
        ,
    },
    .{
        .seconds = &.{ 0.69559, 0.89406, 1.09278, 0.68969, 0.89663, 1.08459 },
        .line =
        \\land! db 1 glue .15 = made sheath.slice [.12|.14|.16] [1020|860|740] .3 1
        \\ + made sheath.quiver [820|700|590] [.7|.9|1.1] [17|15|13] 1 at 30 v .7
        ,
    },
    .{
        .line =
        \\hold lean until throw loop 1900 db -16 glue 0 = made sheath.draw 0 [1020|890|760] .4 .8
        ,
    },
    .{
        .seconds = &.{ 0.52553, 0.61269, 0.77603, 0.50469, 0.60688, 0.79306 },
        .line =
        \\throw db -4 glue .1 = made sheath.draw [.12|.14|.16] [1310|1130|970] [.5|.65|.8] .2 1
        ,
    },
    .{
        .seconds = &.{ 0.19347, 0.19213, 0.18847, 0.18994, 0.19100, 0.18066 },
        .line =
        \\grab db -12 glue 0 = made sheath.draw .09 [1890|1600|1390] .14 .7 .5
        ,
    },
    .{
        .seconds = &.{ 1.15872, 1.41794, 1.87056, 1.12500, 1.46650, 1.84713 },
        .line =
        \\haul! db 2 glue .1 = made sheath.draw [.4|.48|.56] [1150|970|820] [1|1.3|1.6] .6 1.5
        ,
    },
    .{
        .seconds = &.{ 0.53463, 0.53963, 0.49728, 0.55131, 0.54878, 0.52188 },
        .line =
        \\bend1 db -13 glue 0 = made sheath.draw .3 [860|740|640] .35 .7 0
        ,
    },
    .{
        .seconds = &.{ 0.59391, 0.61184, 0.61047, 0.59844, 0.60472, 0.59806 },
        .line =
        \\bend2 db -11 glue 0 = made sheath.draw .32 [1020|880|750] .4 .5 0
        ,
    },
    .{
        .seconds = &.{ 0.74013, 0.70094, 0.72281, 0.72891, 0.71728, 0.72072 },
        .line =
        \\bend3 db -8 glue 0 = made sheath.draw .36 [1230|1060|900] .5 .3 .4
        ,
    },
    .{
        .seconds = &.{ 0.18741, 0.19734, 0.20638, 0.18684, 0.19578, 0.20628 },
        .line =
        \\fall db -8 glue 0 = made sheath.slice [.19|.2|.21] [1310|1020|790] [.1|.14|.2] 0
        ,
    },
    .{
        .seconds = &.{ 1.07791, 1.38753, 1.77169, 1.07822, 1.38141, 1.78225 },
        .line =
        \\bury! db 3 glue .15 = made sheath.slice [.14|.17|.2] [900|760|650] .4 1
        \\ + made sheath.quiver [640|540|450] [1.1|1.4|1.8] [15|13|11] [1.1|1.4|1.8] at 24 v .85
        ,
    },
    .{
        .seconds = &.{ 0.54797, 0.59666, 0.65231, 0.56088, 0.59925, 0.64256 },
        .line =
        \\sink db -14 glue 0 = made sheath.draw [.4|.45|.5] [780|660|570] .25 .8 0
        ,
    },
});

test {
    _ = sheath;
}
