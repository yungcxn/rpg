//! the zombie's gallows heard: a hanging, done in order, and a drum that stops before the trap

const machine = @import("engine:audio/made/machine.zig");
const drum = @import("gallows/drum.zig");

// picked on the fourth page of 2026-12-31: the drum stops
pub const sounds = machine.sounds_with("drum_gallows", &drum.makers, &.{
    .{
        .seconds = &.{ 0.20981, 0.21753, 0.23084, 0.20697, 0.21463, 0.23016 },
        .line =
        \\whip db -11 glue 0 = made drum.ratchet 4 [.17|.18|.2] [820|720|600] .2
        ,
    },
    .{
        .seconds = &.{ 0.18953, 0.19884, 0.19884, 0.18934, 0.19909, 0.19906 },
        .line =
        \\throw db -11 glue 0 = made drum.runsoff [.19|.2|.2] 480 [1500|1300|1100]
        ,
    },
    .{
        .seconds = &.{ 0.29156, 0.29159, 0.29431, 0.29666, 0.29566, 0.29444 },
        .line =
        \\close1 db -4.5 glue .1 = made drum.snaps .6 [190|165|140] .6 .5
        ,
    },
    .{
        .seconds = &.{ 0.32688, 0.32569, 0.32447, 0.32934, 0.32706, 0.32813 },
        .line =
        \\close2 db -4 glue .1 = made drum.snaps .7 [172|150|127] .7 .6
        ,
    },
    .{
        .seconds = &.{ 0.36641, 0.36488, 0.36672, 0.36653, 0.36203, 0.36441 },
        .line =
        \\close3 db -3.5 glue .1 = made drum.snaps .8 [158|137|115] .8 .7
        ,
    },
    .{
        .seconds = &.{ 0.34450, 0.36378, 0.40622, 0.33803, 0.36478, 0.40759 },
        .line =
        \\up db -13 glue 0 = made drum.ratchet [5|6|7] [.3|.32|.36] [640|560|470] .8
        ,
    },
    .{
        .line =
        \\hold sway until still loop 2580 db -17 glue 0 = made drum.roll 0 19 .35 .35 [128|116|102]
        \\    .8
        ,
    },
    .{
        .seconds = &.{ 0.59997, 0.59422, 0.57650, 0.60000, 0.59428, 0.57656 },
        .line =
        \\pass1 db -9 glue .1 = made drum.stroke [122|110|98] .7 .4
        ,
    },
    .{
        .seconds = &.{ 0.59728, 0.58575, 0.55500, 0.59744, 0.58591, 0.55516 },
        .line =
        \\pass2 db -8 glue .1 = made drum.stroke [116|104|92] .65 .4
        ,
    },
    .{
        .seconds = &.{ 0.59875, 0.57700, 0.54288, 0.59878, 0.57703, 0.54303 },
        .line =
        \\pass3 db -7 glue .1 = made drum.stroke [110|98|86] .6 .45
        ,
    },
    .{
        .seconds = &.{ 0.17363, 0.17350 },
        .line =
        \\knock1 db -9 glue .1 = made drum.boards 1 .02 260 .2
        ,
    },
    .{
        .seconds = &.{ 0.17972, 0.18631, 0.18347, 0.18466, 0.18516, 0.18503 },
        .line =
        \\knock2 db -6 glue .1 = made drum.boards 2 .03 [240|215|190] .3
        ,
    },
    .{
        .seconds = &.{ 0.20097, 0.19500, 0.20019, 0.20041, 0.19381, 0.19975 },
        .line =
        \\knock3 db -5 glue .1 = made drum.boards 3 .045 [220|195|170] .4
        ,
    },
    .{
        .seconds = &.{ 0.21356, 0.21088, 0.20819, 0.21656, 0.21725, 0.21709 },
        .line =
        \\knock4 db -4 glue .1 = made drum.boards 4 .06 [200|175|150] .5
        ,
    },
    .{
        .seconds = &.{ 0.37566, 0.37619, 0.37556, 0.37644, 0.38100, 0.37638 },
        .line =
        \\break db -4 glue .15 = made drum.trap [.2|.3|.4] 0 .3 0
        ,
    },
    .{
        .seconds = &.{ 0.43134, 0.43328, 0.43400, 0.43328, 0.43553, 0.43288 },
        .line =
        \\reel db -13 glue 0 = made drum.ratchet [9|10|11] .4 900 0
        ,
    },
    .{
        .seconds = &.{ 0.61313, 0.59353, 0.55784, 0.61297, 0.59344, 0.55784 },
        .line =
        \\still db -12 glue .1 = made drum.stroke [112|100|88] .8 .6
        ,
    },
    .{
        .seconds = &.{ 0.76859, 0.79306, 0.81256, 0.76988, 0.79159, 0.80978 },
        .line =
        \\round db -6 glue 0 = made drum.roll [.72|.74|.76] [22|24|26] .15 1 [124|112|98] [.6|.5|.4]
        ,
    },
    .{
        .seconds = &.{ 0.08056, 0.08003 },
        .line =
        \\let db -11 glue 0 = made drum.ratchet 1 .02 1050 0
        ,
    },
    .{
        .seconds = &.{ 0.98391, 1.02022, 1.57741, 0.97531, 1.02203, 1.57541 },
        .line =
        \\land1! db 3 glue .15 = made drum.trap [.6|.8|1] .016 [.6|.75|.9] [2|2|3] [.44|.48|.52]
        ,
    },
    .{
        .seconds = &.{ 0.26234, 0.25172, 0.25622, 0.26253, 0.26797, 0.25650 },
        .line =
        \\land db -3 glue .15 = made drum.snaps .9 [140|120|100] .9 .2
        ,
    },
    .{
        .seconds = &.{ 0.36650, 0.36638, 0.37425, 0.36550, 0.36534, 0.36759 },
        .line =
        \\lift db -11 glue 0 = made drum.ratchet [6|6|7] .32 [600|520|440] .9
        ,
    },
    .{
        .seconds = &.{ 0.17763, 0.17356, 0.17084, 0.17622, 0.17538, 0.17866 },
        .line =
        \\plant db -4 glue .15 = made drum.boards 2 .02 [92|82|72] .8
        ,
    },
    .{
        .seconds = &.{ 0.26081, 0.25819, 0.25772, 0.26084, 0.25834, 0.25766 },
        .line =
        \\drop db -7 glue .1 = made drum.snaps .5 [210|185|160] .5 .2
        ,
    },
    .{
        .seconds = &.{ 0.20109, 0.20219, 0.19800, 0.20131, 0.19975, 0.20213 },
        .line =
        \\hand db -11 glue 0 = made drum.boards 2 .05 [300|265|225] .7
        ,
    },
    .{
        .seconds = &.{ 0.21966, 0.21947 },
        .line =
        \\leap db -10 glue 0 = made drum.roll .17 34 .3 1 190 .2
        ,
    },
    .{
        .seconds = &.{ 0.21984, 0.21819, 0.21806, 0.22000, 0.22025, 0.21822 },
        .line =
        \\seize db -6 glue .1 = made drum.snaps .6 [240|210|180] .3 0
        ,
    },
    .{
        .seconds = &.{ 0.31072, 0.30856, 0.31006, 0.30803, 0.30806, 0.31763 },
        .line =
        \\pull db -9 glue 0 = made drum.ratchet [5|5|6] .26 [560|490|410] 1
        ,
    },
    .{
        .seconds = &.{ 0.16397, 0.16588, 0.16688, 0.16584, 0.16481, 0.16681 },
        .line =
        \\butt db -5 glue .1 = made drum.boards 1 .01 [175|155|135] .6
        ,
    },
    .{
        .seconds = &.{ 0.54156, 0.54703, 0.53169, 0.54228, 0.54231, 0.54038 },
        .line =
        \\rend1! db 3 glue .15 = made drum.trap [.5|.7|.95] .014 [.5|.7|.9] 1 .5
        ,
    },
    .{
        .seconds = &.{ 0.61975, 0.58863, 0.56963, 0.61988, 0.58869, 0.56972 },
        .line =
        \\answer db -7 glue .15 = made drum.stroke [104|92|80] .8 .8
        ,
    },
    .{
        .seconds = &.{ 0.22078, 0.22613, 0.22363, 0.22575, 0.21863, 0.22478 },
        .line =
        \\free db -9 glue .1 = made drum.boards 2 .07 [130|115|100] .5
        ,
    },
    .{
        .seconds = &.{ 1.11619, 1.09600, 1.04681, 1.11625, 1.09609, 1.04684 },
        .line =
        \\home db -11 glue .1 = made drum.stroke [108|96|84] .8 .7 2 .5
        ,
    },
});

test {
    _ = drum;
}
