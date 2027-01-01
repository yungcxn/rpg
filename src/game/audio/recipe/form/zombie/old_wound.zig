//! the zombie's change heard: the sword was in him all along; drawn out again, he breathes

const machine = @import("engine:audio/made/machine.zig");
const meat = @import("old_wound/meat.zig");
const pulled = @import("old_wound/pulled.zig");
const old_wound_breath = @import("old_wound/breath.zig");
const wood = @import("himself/wood.zig");
const loam = @import("himself/loam.zig");
const fetters = @import("himself/fetters.zig");
const bones = @import("arm/bones.zig");
const sheath = @import("sword/sheath.zig");

const makers = meat.makers ++ pulled.makers ++ old_wound_breath.makers ++ wood.makers ++
    loam.makers ++ fetters.makers ++ bones.makers ++ sheath.makers;

// picked on the page of 2026-12-31: the old wound
pub const sounds = machine.sounds_with("old_wound", &makers, &.{
    // his heart misses, steel comes out of him from inside
    .{
        .seconds = &.{0.33100},
        .line =
        \\wrong db -9 glue 0 = made meat.beat 58 1 .3 .7
        \\ + made meat.squelch .12 200 700 -1 .5 at 40 v .5
        ,
    },
    .{
        .seconds = &.{ 0.30788, 0.41456, 0.52550 },
        .line =
        \\through! db 3 glue 0 = made meat.pierce .07 1300 1
        \\ + made meat.chop [.7|.85|1] .5 at 6
        \\ + made sheath.slice [.3|.4|.5] [900|700|480] [.5|.7|.9] .7 at 10 v .7
        \\ + made dead.ground [140|125|105] 58 [.14|.18|.24] .3 v .8
        ,
    },
    .{
        .seconds = &.{ 0.14103, 0.16006, 0.18047 },
        .line =
        \\hilt db -4 glue 0 = made pulled.notches [.12|.14|.16] [60|52|44] [90|80|66]
        \\    [520|400|290] .05 .4
        \\ + made dead.snap [.8|1|1.3] .05 .8 at 30 v .6
        \\ + made dead.sack [.4|.5|.7] .3 .13 at 24
        ,
    },
    // his heart stops
    .{
        .seconds = &.{ 0.52119, 0.53847, 0.53831 },
        .line =
        \\drain db -8 glue 0 = made meat.beat [58|54|48] 3 .1 .75 1.45
        \\ + made breath.sigh .36 .17 .25 1 v .35
        ,
    },
    .{
        .seconds = &.{ 0.11988, 0.37006, 0.62644 },
        .line =
        \\knees db -6 glue 0 = made dead.sack [.5|.7|.9] .2 [.16|.2|.24]
        \\ + 2+made dead.links [.4|.4|.6] [7|7|14] [1000|1000|760] .04 .3 at 20 v .6
        ,
    },
    .{
        .seconds = &.{0.11991},
        .line =
        \\drip db -15 glue 0 = made meat.spurt .08 9 .5
        ,
    },
    .{
        .seconds = &.{ 0.17853, 0.17853, 0.17541 },
        .line =
        \\head db -5 glue 0 = made bones.joints 4 .1 [520|460|390] 1 1
        ,
    },
    .{
        .seconds = &.{ 0.25481, 0.28041, 0.31469 },
        .line =
        \\rise db -11 glue 0 = made dead.creak [.24|.27|.3] [14|12|10] [32|28|24] [351|277|216]
        \\    hp 170 .7
        \\ + 2+made dead.twigs [.2|.2|.3] [50|50|90] v [.4|.4|.6]
        ,
    },
    // back: it does not want to, it is out, over his head and in the turf
    .{
        .seconds = &.{ 0.24125, 0.24119, 0.24144 },
        .line =
        \\grip db -10 glue 0 = made pulled.strain .24 24 [300|250|200]
        \\ + made dead.creak .22 20 50 340 hp 170 .7 v .6
        ,
    },
    .{
        .seconds = &.{ 0.54884, 0.73081, 0.93350 },
        .line =
        \\draw! db 1 glue 0 = made sheath.draw [.18|.2|.22] [1250|900|620] [.5|.7|1] .6 1
        \\ + made meat.squelch .16 260 1300 1 .6 v .5
        \\ + made meat.beat 60 1 .3 1 at 60 v .8
        ,
    },
    .{
        .seconds = &.{ 0.19347, 0.21563, 0.23800 },
        .line =
        \\over db -5 glue 0 = made pulled.whoom [.2|.22|.24] [240|180|130] .3
        \\ + noise bp 500>1700@120 1.4 a 40 d 60 v .5
        ,
    },
    .{
        .seconds = &.{ 0.36056, 0.46250, 0.64225 },
        .line =
        \\turf db -1 glue 0 = made pulled.bite [.1|.12|.16] [420|320|230] .4
        \\ + made dead.sack [.6|.8|1] .4 .16
        \\ + made sheath.quiver [420|320|230] [.4|.5|.7] 13 .5 at 20 v .4
        ,
    },
    // he breathes; what it was is rust
    .{
        .seconds = &.{0.95241},
        .line =
        \\lives db -5 glue 0 = made breath.gasp .28 .17 .3
        \\ + made meat.beat 66 2 .42 .55 .9 at 220 v .5
        ,
    },
    .{
        .seconds = &.{ 0.39322, 0.46988, 0.56247 },
        .line =
        \\rust db -14 glue 0 = made dead.slump [.45|.55|.7] [.1|.2|.35] .1 hp 500 .7
        \\ + made dead.earth .4 40 400 2200 v .4
        ,
    },
});

test {
    _ = meat;
    _ = pulled;
    _ = old_wound_breath;
}
