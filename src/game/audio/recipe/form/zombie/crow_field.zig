//! the field of crows heard: one asks who comes, all of them answer; to the dead man they chuckle

const machine = @import("engine:audio/made/machine.zig");
const calls = @import("crow_field/calls.zig");
const feathers = @import("crow_field/feathers.zig");
const crow = @import("himself/crow.zig");

const makers = calls.makers ++ feathers.makers ++ crow.makers;

// picked on the page of 2027-01-01: one asks
pub const sounds = machine.sounds_with("crow_field", &makers, &.{
    // an old one asks who comes
    .{
        .seconds = &.{ 0.32256, 0.34619 },
        .line =
        \\looks db -8 glue 0 room .25 .12 3000 = made field.says 0 440 .35 .19
        ,
    },
    // the whole field shouts the answer and goes up
    .{
        .seconds = &.{ 0.56497, 0.57028 },
        .line =
        \\rises! db 0 glue 0 = made field.says 3 400 .5 .17
        \\ + made field.mobbed .4 3 450 .9 .45 at 150 v .9
        \\ + made field.flock .3 12 .4 1 .6 at 40 v .18
        ,
    },
    .{
        .seconds = &.{ 0.94744, 0.94675 },
        .line =
        \\wall db 0 glue 0 = made field.mobbed .56 5 430 .2 .5
        \\ + made field.flock .95 14 .3 1 .7 v .14
        ,
    },
    // the old one has the last word
    .{
        .seconds = &.{ 0.63922, 0.65122 },
        .line =
        \\turned db 3 glue 0 room .35 .14 2600 = made field.says 2 318 .6 .46
        ,
    },
    // they let go of him, sit down again, one more word
    .{
        .seconds = &.{ 0.49909, 0.49872 },
        .line =
        \\lets db -12 glue 0 = made field.flock .5 9 .1 1 .9
        ,
    },
    .{
        .seconds = &.{ 0.22884, 0.22600 },
        .line =
        \\lands1 db -18 glue 0 = made dead.wings 2 .15 .1
        ,
    },
    .{
        .seconds = &.{ 0.31063, 0.31191 },
        .line =
        \\lands2 db -17 glue 0 = made dead.wings 2 .14 .1
        \\ + made field.talons 3 .07 700 .6 at 200 v .5
        ,
    },
    .{
        .seconds = &.{ 0.38728, 0.39597 },
        .line =
        \\calm db -10 glue 0 room .35 .18 2200 = made field.says 1 400 .5 .2
        ,
    },
    // the dead man: they chuckle low and make room, one rides along
    .{
        .seconds = &.{ 0.56359, 0.55866 },
        .line =
        \\aside db -11 glue 0 = made field.chuckle 2 5 .044 640
        \\ + made dead.wings 2 .13 0 at 60 v .3
        ,
    },
    .{
        .seconds = &.{ 0.53919, 0.53828 },
        .line =
        \\up db -14 glue 0 = made dead.wings 4 .15 0
        ,
    },
    .{
        .seconds = &.{ 0.19006, 0.19413 },
        .line =
        \\hop db -19 glue 0 = made dead.wings 2 .12 0
        ,
    },
    .{
        .seconds = &.{ 0.13975, 0.13638 },
        .line =
        \\rides db -12 glue 0 = made field.talons 4 .08 620 .6
        ,
    },
    .{
        .seconds = &.{ 0.80209, 0.85478 },
        .line =
        \\near db -9 glue 0 = made field.chuckle 3 4 .05 520
        ,
    },
    // he is through: it flies home, it is shut behind him
    .{
        .seconds = &.{ 0.64106, 0.64978 },
        .line =
        \\leaves db -7 glue 0 = made field.says 1 455 .35 .2
        \\ + made dead.wings 4 .15 0 at 120 v .45
        ,
    },
    .{
        .seconds = &.{ 0.53100, 0.52631 },
        .line =
        \\shut db -14 lp 1700 glue 0 room .5 .3 1800 = made field.says 1 390 .4 .22
        ,
    },
});

test {
    _ = calls;
    _ = feathers;
}
