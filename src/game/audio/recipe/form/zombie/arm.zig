//! the zombie's own arm heard: all joints, they crack one after another as it closes and climbs

const machine = @import("engine:audio/made/machine.zig");
const bones = @import("arm/bones.zig");

// picked on the third page of 2026-12-31: finger by finger
pub const sounds = machine.sounds_with("own_arm", &bones.makers, &.{
    .{
        .seconds = &.{ 0.16566, 0.17466, 0.19697, 0.16038, 0.17516, 0.18784 },
        .line =
        \\reach db -12 glue 0 = made bones.joints [3|4|6] [.09|.1|.12] [620|540|460] 1
        ,
    },
    .{
        .seconds = &.{ 0.20072, 0.22838, 0.24894, 0.21175, 0.22588, 0.24822 },
        .line =
        \\grip db -5 glue .15 = made bones.joints 1 .01 [420|360|300] 0 1
        \\ + made bones.joints [4|5|7] [.1|.12|.14] [520|440|360] 1 [.8|1|1.2] v .85 at 26
        ,
    },
    .{
        .seconds = &.{ 0.19909, 0.20078, 0.20122, 0.20022, 0.20084, 0.20119 },
        .line =
        \\ram db -7.5 glue .2 = made bones.joints 1 .02 [330|290|240] 0 1
        \\ + made bones.breaks [260|220|180] .12 1 .9 v .5
        ,
    },
    .{
        .seconds = &.{ 0.17203, 0.19928, 0.22541, 0.17019, 0.19309, 0.22959 },
        .line =
        \\climb1 db -7.5 glue .1 = made bones.joints [2|4|6] [.09|.12|.15] [640|520|420] 1 .7
        ,
    },
    .{
        .seconds = &.{ 0.22594, 0.23244, 0.22703, 0.23191, 0.22566, 0.23053 },
        .line =
        \\climb2 db -6 glue .1 = made bones.joints [4|6|9] .15 [640|540|440] 1 1
        ,
    },
    .{
        .line =
        \\hold drag until let,sling,lift loop 2300 db -12 glue 0 = made bones.marrow 0
        \\    [360|300|240] [16|20|26]
        ,
    },
    .{
        .seconds = &.{ 0.23069, 0.22397, 0.22516, 0.23028, 0.22978, 0.23469 },
        .line =
        \\let db -9 glue .1 = made bones.joints [3|4|5] .16 [560|480|400] -1
        ,
    },
    .{
        .seconds = &.{ 0.31744, 0.31806, 0.31634, 0.31931, 0.31944, 0.31888 },
        .line =
        \\sling db -9 glue 0 = made bones.marrow .32 [330|280|230] 60
        ,
    },
    .{
        .seconds = &.{ 0.26019, 0.25934, 0.25388, 0.26013, 0.25925, 0.25631 },
        .line =
        \\flung db -3.5 glue .2 = made bones.breaks [280|230|190] .18 [4|5|7] .6
        ,
    },
    .{
        .seconds = &.{ 0.29909, 0.31472, 0.32534, 0.30613, 0.32081, 0.32772 },
        .line =
        \\lift db -9 glue 0 = made bones.joints [5|6|8] [.24|.25|.26] [460|400|340] -1
        ,
    },
    .{
        .seconds = &.{ 0.30544, 0.31294, 0.34131, 0.30553, 0.31306, 0.31306 },
        .line =
        \\smash db -2 glue .2 = made bones.breaks [200|170|140] [.26|.32|.4] [6|8|10] .8
        ,
    },
    .{
        .seconds = &.{ 1.29700, 1.47719, 1.72600, 1.28753, 1.48763, 1.72088 },
        .line =
        \\smash! db 3 glue .2 = made bones.breaks [180|150|120] [.34|.42|.52] [7|10|14] 1
        \\ + made bones.joints [4|5|7] [.7|.85|1.05] [520|440|360] -.5 .8 v .26 at [520|560|600]
        ,
    },
    .{
        .seconds = &.{ 1.29625, 1.47644, 1.72381, 1.28828, 1.48591, 1.72606 },
        .line =
        \\hurl! db 3 glue .2 = made bones.breaks [180|150|116] [.36|.44|.56] [7|10|15] 1
        \\ + made bones.joints [4|5|7] [.7|.85|1.05] [520|440|360] -.5 .8 v .26 at [520|560|600]
        ,
    },
    .{
        .line =
        \\hold crawl until back loop 2600 db -13 glue 0 = made bones.fingers 0 [3|3.4|3.8]
        \\    [820|700|580] [4|5|7]
        ,
    },
    .{
        .seconds = &.{ 0.18394, 0.17831, 0.18169, 0.18588, 0.18075, 0.17531 },
        .line =
        \\back db -8 glue .1 = made bones.joints [4|5|7] .1 [560|470|380] 1 .5
        ,
    },
});

test {
    _ = bones;
}
