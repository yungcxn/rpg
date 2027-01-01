//! his crows heard at work: the old one calls, two answer on the beat, they let go and laugh

const machine = @import("engine:audio/made/machine.zig");
const calls = @import("crow_field/calls.zig");
const crow = @import("himself/crow.zig");
const loam = @import("himself/loam.zig");
const wood = @import("himself/wood.zig");

const makers = calls.makers ++ crow.makers ++ loam.makers ++ wood.makers;

// picked on the page of 2027-01-01: they call the stroke
pub const sounds = machine.sounds_with("bearers", &makers, &.{
    // to fetch it he only knocks twice in his throat
    .{
        .seconds = &.{ 0.11241, 0.11259, 0.11272, 0.09494, 0.09522, 0.09547 },
        .line =
        \\grab db -11 glue 0 = made dead.tok 2 .055 [720|680|640] .05
        ,
    },
    .{
        .seconds = &.{ 0.27016, 0.26972, 0.27009, 0.26025, 0.26025, 0.26025 },
        .line =
        \\come db -10 glue 0 = made field.says 1 [340|320|300] .45 .13
        \\ + made field.says 1 455 .3 .1 at 150 v .5
        \\ + made field.says 1 420 .35 .1 at 172 v .4
        ,
    },
    .{
        .seconds = &.{ 0.19188, 0.19103, 0.18916, 0.18594, 0.18675, 0.18491 },
        .line =
        \\free db -11 glue 0 = made field.chuckle 1 5 .036 [600|560|520]
        ,
    },
    // the thud is the same for all
    .{
        .seconds = &.{ 0.19563, 0.19900, 0.19956, 0.19694, 0.20216, 0.20947 },
        .line =
        \\land db -4 glue .2 = made dead.sack [.55|.7|.85] .1 [.16|.18|.2]
        \\ + made dead.trunk [.4|.5|.6] .05 .3 v .5
        ,
    },
});
