//! the zombie himself heard: his limp, the ground that gives way under his lurch, blows, his crows

const machine = @import("engine:audio/made/machine.zig");
const wood = @import("himself/wood.zig");
const loam = @import("himself/loam.zig");
const lungs = @import("himself/lungs.zig");
const crow = @import("himself/crow.zig");
const fetters = @import("himself/fetters.zig");

const makers = wood.makers ++ loam.makers ++ lungs.makers ++ crow.makers ++ fetters.makers;

// picked on the page of 2026-12-31: the dead tree, the ground gives way, through shut teeth,
// carrion crows
pub const sounds = own ++ in_the_lurch;

const own = machine.sounds_with("zombie", &makers, &.{
    // his limp: wood in him creaks as the leg is dragged, shorter than picked: in game his stride
    // is 0.4 s, on the page it was 0.6
    .{
        .seconds = &.{ 0.12175, 0.11681, 0.13741, 0.11419, 0.12328, 0.12516 },
        .line =
        \\foot db -13 glue 0 = made dead.trunk [.55|.7|.85] .012 .3 lp [1100|900|800] .7
        ,
    },
    .{
        .seconds = &.{ 0.21578, 0.25491, 0.29466, 0.21803, 0.25113, 0.29175 },
        .line =
        \\drag db -13 glue 0 = made dead.creak [.2|.24|.28] [17|13|11] [40|38|34] [351|277|216]
        \\    hp 170 .7
        \\ + 2+made dead.twigs [.16|.2|.24] [40|60|85] v [.3|.35|.45]
        ,
    },
    .{
        .seconds = &.{ 0.08716, 0.10372, 0.09878, 0.10031, 0.11103, 0.12116 },
        .line =
        \\run db -12 glue 0 = made dead.trunk [.5|.65|.8] .01 .4 lp 1300 .7
        \\ + made dead.snap [.7|1|1.3] .05 .6 at 26 v [.22|.32|.4]
        ,
    },
    // his chains come after it: heard from his second level on
    .{
        .seconds = &.{ 0.26844, 0.25091, 0.27159, 0.28559, 0.29309, 0.43606 },
        .line =
        \\chain db -17 glue 0 = made dead.links [.3|.3|.42] [4|5|8] [900|900|700] .03 .8
        \\ + made dead.creak .2 16 30 446 hp 170 .7 v .4
        ,
    },
    // the lurch: roots tear, a bank of earth slides and buries who lies there
    .{
        .seconds = &.{ 0.24672, 0.29569, 0.30603, 0.24663, 0.29672, 0.30119 },
        .line =
        \\lean db -12 glue 0 = made dead.turf [.24|.27|.3] [.7|.85|1] 5
        \\ + 2+made dead.slump .3 [.2|.2|.5] .24 v [.5|.5|.8]
        ,
    },
    .{
        .seconds = &.{ 0.40225, 0.48103, 0.54928, 0.40631, 0.47834, 0.54894 },
        .line =
        \\fall db -10 glue 0 = made dead.slump [.4|.48|.55] [.2|.4|.7] [.36|.42|.5]
        ,
    },
    .{
        .seconds = &.{ 0.10413, 0.15250, 0.18047, 0.11781, 0.15063, 0.18363 },
        .line =
        \\catch db -11 glue 0 = made dead.sack [.4|.6|.8] .4 [.14|.17|.2]
        ,
    },
    .{
        .seconds = &.{ 0.17984, 0.20916, 0.29044, 0.17497, 0.21469, 0.25956 },
        .line =
        \\meet db -3 glue 0 = made dead.sack [.6|.8|1] .5 [.2|.24|.28]
        \\ + made dead.earth [.2|.26|.32] 60 220 1100 1 v .8
        ,
    },
    .{
        .seconds = &.{ 0.53113, 0.80156, 1.45547, 0.53444, 0.74163, 1.37116 },
        .line =
        \\slam! db 3 glue 0 = made dead.slump [.6|.9|1.5] [.5|.8|1] [.025|.035|.05]
        \\ + made dead.ground [140|115|95] [66|56|48] [.2|.28|.42] .5 v [.8|.9|1]
        \\ + 3+made dead.slump .8 .5 .2 at 520 v .35
        ,
    },
    .{
        .seconds = &.{ 0.30234, 0.45744, 0.63488, 0.30478, 0.47138, 0.67459 },
        .line =
        \\rise db -14 glue 0 = made dead.earth [.4|.5|.7] [16|22|30] [240|200|170] 1000 0
        \\ + made dead.turf .3 .6 2 v .4
        ,
    },
    // a blow: dull, what it presses out of him
    .{
        .seconds = &.{ 0.17906, 0.21106, 0.26231, 0.17844, 0.21125, 0.26113 },
        .line =
        \\blow db -3 glue 0 = made dead.sack [.35|.5|.7] .1 [.12|.14|.17] v .8
        \\ + made dead.grunt [138|118|100] [.17|.2|.25] [.2|.24|.3] at 18
        ,
    },
    .{
        .seconds = &.{ 0.35563, 0.76863, 1.06722 },
        .line =
        \\last! db 1 glue 0 = made dead.sack [.6|.8|1] .1 [.16|.2|.24] v .8
        \\ + made dead.roar [158|132|106] [.34|.46|.6] [.19|.23|.3] [.5|.8|1] .02 hp 90 .7 at 24
        \\ + 2+made dead.wound [.4|.4|.6] [300|300|220] .8 .2 at [330|380|480] v .4
        ,
    },
    // no strength left: the hole whistles, in and out, not his mouth
    .{
        .seconds = &.{ 0.78994, 0.83003, 0.87069, 0.78922, 0.83075, 0.87050 },
        .line =
        \\tired db -4 glue 0 = made dead.gulp [.34|.36|.4] [330|300|250] .55 .3
        \\ + made dead.wound [.42|.46|.5] [310|280|230] .7 .5 at 380 v .8
        ,
    },
    // the crows: they call before they fall, the others answer
    .{
        .seconds = &.{ 0.48563, 0.46375, 0.58700, 0.46094, 0.46044, 0.59763 },
        .line =
        \\wing db -19 glue 0 = made dead.wings [3|3|4] [.19|.18|.17] [0|.1|.4]
        ,
    },
    .{
        .seconds = &.{ 0.22028, 0.78806, 1.01397, 0.28500, 0.81294, 0.98359 },
        .line =
        \\call db -4 glue 0 = made dead.caw [1|2|2] [.4|.34|.3] [455|430|390] [.4|.55|.8]
        \\    [.27|.25|.25]
        \\ + 2+made dead.caw [2|2|3] [.38|.38|.31] [500|500|470] [.5|.5|.8] .22
        \\    at [240|240|170] lp 1900 .7 v [.3|.3|.42]
        ,
    },
    .{
        .seconds = &.{ 0.26247, 0.23959, 0.21953, 0.25966, 0.23956, 0.21975 },
        .line =
        \\stoop db -10 glue 0 = made dead.dive [.26|.24|.22] [1300|1300|1200] [.15|.25|.5] v .6
        \\ + made dead.caw 1 .3 [390|370|330] [.7|.8|1] [.15|.14|.14] at 20 v .8
        ,
    },
    .{
        .seconds = &.{ 0.08344, 0.09069, 0.09072, 0.08903, 0.08928, 0.10141 },
        .line =
        \\peck db -3 glue 0 = made dead.peck [.9|1|1.15] [620|560|480] [.04|.045|.055] [.3|.4|.6]
        ,
    },
    .{
        .seconds = &.{ 0.30325, 0.30325, 0.30325, 0.28441, 0.28444, 0.28441 },
        .line =
        \\tear db -7 glue 0 = made dead.snap [.5|.6|.8] .06 1
        \\ + made dead.caw 1 .3 [520|490|450] [.5|.6|.9] .13 at 70 v .7
        \\ + made dead.wings 2 .15 .2 at 60 v .4
        ,
    },
    .{
        .seconds = &.{ 0.06034, 0.05984, 0.06038, 0.06106, 0.06103, 0.06197 },
        .line =
        \\drop db -16 glue 0 = made dead.iron [900|760|620] .05 lp 3000 .7
        \\ + made dead.sack .1 0 .08 v .7
        ,
    },
});

// what a line is called picks its takes: this one was picked as a chain too
const in_the_lurch = machine.sounds_with("zombie_lurch", &fetters.makers, &.{.{
    .seconds = &.{ 0.23856, 0.21063, 0.28834, 0.15075, 0.15981, 0.38697 },
    .line =
    \\chain db -16 glue 0 = made dead.links [.25|.25|.35] [4|5|8] [640|640|480] .02 1
    ,
}});

test {
    _ = fetters;
    _ = wood;
    _ = loam;
    _ = lungs;
    _ = crow;
}
