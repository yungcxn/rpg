//! the beats and effects the umbrella's four sets share

const kit = @import("../kit.zig");
const cane = @import("cane.zig");
const scenery = @import("scenery.zig");

const Beat = scenery.Beat;
const Fx = scenery.Fx;
const When = scenery.When;
const Blow = scenery.Blow;
const idle = scenery.idle;
pub const warm = cane.spans[0..4];
pub const cold: []const kit.Color = &cane.dew;
pub const wind = "um_wind";
pub const mixed = "um_mix";
pub const on_shell = 11;

pub const start = [_]Beat{ idle(4), .{ .f = 0, .hold = 6, .aim = -58 } };

pub fn stab(comptime tag: []const u8, comptime second: bool, comptime go: f64) [2]Beat {
    return .{
        .{ .f = if (second) 4 else 1, .hold = 6, .go = -2, .aim = -6, .open = 0 },
        .{
            .f = if (second) 3 else 2,
            .hold = 8,
            .go = go,
            .out = .quart,
            .aim = 0,
            .tag = tag,
        },
    };
}

pub fn opened(comptime tag: []const u8) [1]Beat {
    return .{.{ .f = 5, .hold = 6, .go = -2, .aim = -6, .open = 1, .tag = tag }};
}

/// feet that pass each other, the cloth steady before him
pub fn strolls(comptime n: usize) [n]Beat {
    var out: [n]Beat = undefined;
    for (&out, 0..) |*beat, k| beat.* = .{
        .f = ([4]u8{ 6, 18, 7, 19 })[k % 4],
        .hold = 3,
        .go = 3,
        .out = null,
        .flex = true,
    };
    return out;
}

/// how far before a foe the open cloth takes its claw
pub const guard = -34;

/// a claw lands on the cloth: he slides on his heels
pub fn bump(comptime tag: []const u8, comptime hold: u8, comptime foe: usize) [1]Beat {
    return .{.{
        .f = 17,
        .hold = hold,
        .go = -5,
        .out = .quart,
        .aim = -6,
        .tag = tag,
        .onto = .{ foe, guard },
    }};
}

/// the blow under the cloth takes him up, `n` turns the cane has made
pub fn flung(comptime high: f64, comptime n: f64) [2]Beat {
    return .{
        .{
            .move = mixed,
            .f = 0,
            .hold = 7,
            .go = 12,
            .lift = high,
            .aim = n * 360 - 88,
            .open = 1,
            .full = 1.4,
            .flex = true,
            .tag = "fly",
        },
        .{
            .move = mixed,
            .f = 1,
            .hold = 7,
            .go = 10,
            .out = null,
            .aim = n * 360 - 82,
            .full = 0,
            .flex = true,
        },
    };
}

/// tucked round the shaft, then down with it into the shell of `foe`
pub fn into(comptime tag: []const u8, comptime foe: usize, comptime n: f64) [3]Beat {
    return .{
        .{ .f = 16, .hold = 5, .go = 6, .lift = 26, .aim = n * 360 + 62, .open = 0, .flex = true },
        .{
            .f = 12,
            .hold = 3,
            .lift = on_shell,
            .falls = true,
            .shell = true,
            .aim = n * 360 + 90,
        },
        .{ .f = 12, .hold = 4, .sunk = true, .tag = tag, .onto = .{ foe, 0 } },
    };
}

/// the same into the earth: he lands `beside` from a foe, or where he is
pub fn earthed(
    comptime tag: []const u8,
    comptime foe: ?usize,
    comptime beside: f64,
    comptime n: f64,
) [4]Beat {
    return .{
        .{ .f = 16, .hold = 5, .go = 6, .lift = 26, .aim = n * 360 + 62, .open = 0, .flex = true },
        .{ .f = 12, .hold = 3, .lift = 0, .falls = true, .aim = n * 360 + 84 },
        .{
            .f = 20,
            .hold = 6,
            .aim = n * 360 + 82,
            .sunk = true,
            .tag = tag,
            .onto = if (foe) |index| .{ index, beside } else null,
        },
        .{ .move = mixed, .f = 9, .hold = 7, .go = 1, .aim = n * 360 + 86, .sunk = true },
    };
}

/// down before a big one: the cane swings behind his back, away from it, and he falls clear of its
/// horn; `n` is the turns the cane has made, it ends one short of them
pub fn down_before(comptime tag: []const u8, comptime foe: usize, comptime n: f64) [4]Beat {
    var out = earthed(tag, foe, before, n - 1);
    out[0] = .{
        .move = mixed,
        .f = 1,
        .hold = 7,
        .go = 6,
        .lift = 26,
        .aim = n * 360 - 246,
        .open = 0,
        .flex = true,
        .behind = true,
    };
    return out;
}

/// off a shell again: the cane drawn out, the cloth open over him
pub fn springs(comptime go: f64, comptime n: f64) [2]Beat {
    return .{
        .{
            .move = wind,
            .f = 6,
            .hold = 6,
            .go = go * 0.5,
            .lift = 27,
            .aim = n * 360 + 114,
            .flex = true,
        },
        .{
            .move = wind,
            .f = 4,
            .hold = 6,
            .go = go * 0.5,
            .lift = 20,
            .aim = n * 360 + 270,
            .open = 1,
            .flex = true,
        },
    };
}

/// feet down out of the air, the cloth shut on the way
pub fn settle(comptime go: f64, comptime n: f64) [4]Beat {
    return .{
        .{
            .move = wind,
            .f = 7,
            .hold = 8,
            .go = go * 0.7,
            .lift = 0,
            .aim = n * 360 - 98,
            .tag = "down",
        },
        .{ .move = wind, .f = 7, .hold = 6, .go = go * 0.3, .aim = n * 360 - 110, .open = 0 },
        .{ .move = wind, .f = 10, .hold = 5, .aim = n * 360 - 58 },
        idle(9),
    };
}

/// off a shell to the ground beside it, under the open cloth
pub fn leaves(comptime go: f64, comptime n: f64) [4]Beat {
    return .{
        .{ .move = wind, .f = 6, .hold = 6, .go = go * 0.5, .lift = 19, .aim = n * 360 + 114 },
        .{
            .move = wind,
            .f = 7,
            .hold = 8,
            .go = go * 0.5,
            .lift = 0,
            .aim = n * 360 + 262,
            .open = 1,
            .tag = "down",
        },
        .{ .move = wind, .f = 7, .hold = 5, .aim = n * 360 + 250, .open = 0 },
        idle(9),
    };
}

/// up from his knee, the cane pulled out of the earth and swung behind him
pub fn rises(comptime hold: u8, comptime n: f64) [4]Beat {
    return .{
        .{ .f = 21, .hold = hold, .go = -2, .aim = n * 360 + 156 },
        .{ .f = 14, .hold = 8, .aim = n * 360 + 280, .swings = true },
        .{ .f = 0, .hold = 6, .aim = n * 360 + 300 },
        idle(9),
    };
}

/// the same in a hurry
pub fn stands_up(comptime n: f64) [3]Beat {
    return .{
        .{ .move = mixed, .f = 10, .hold = 7, .go = -2, .aim = n * 360 + 150 },
        .{ .f = 0, .hold = 7, .aim = n * 360 + 300 },
        idle(9),
    };
}

/// low, then the cloth pulls him up
pub fn hop(comptime go: f64) [2]Beat {
    return .{
        .{ .move = wind, .f = 10, .hold = 7, .aim = -98, .open = 0, .tag = "low" },
        .{
            .move = wind,
            .f = 2,
            .hold = 8,
            .go = go,
            .lift = 21,
            .aim = -84,
            .open = 1,
            .flex = true,
            .tag = "up",
        },
    };
}

/// down before a big one: he never stands on it
pub const before = -35;

pub fn stabbed(comptime tag: []const u8, comptime foe: usize) [2]Fx {
    return .{
        .{ .at = .{ tag, 1 }, .what = .{ .needle = 1 } },
        .{ .at = .{ tag, 1 }, .on = .{ .foe = .{ foe, -6, -11 } }, .what = .{
            .burst = .{ 10, warm },
        } },
    };
}

pub fn hit(comptime at: When, comptime foe: usize, comptime size: f64, comptime dewy: bool) [2]Fx {
    const colors = if (dewy) cold else warm;
    return .{
        .{ .at = at, .on = .{ .foe = .{ foe, -4, -10 } }, .what = .{ .burst = .{ size, colors } } },
        .{ .at = at, .on = .{ .foe = .{ foe, 2, -10 } }, .what = .{ .sparks = .{
            .n = 5,
            .aim = -20,
            .fan = 60,
            .colors = colors,
        } } },
    };
}

/// the point in a shell: the star under him, clods and dust round it
pub fn pierced(comptime tag: []const u8, comptime foe: usize) [3]Fx {
    return .{
        .{ .at = .{ tag, -1 }, .on = .{ .foe = .{ foe, 0, -13 } }, .what = .{
            .burst = .{ 14, warm },
        }, .behind = true },
        .{ .at = .{ tag, 0 }, .on = .{ .foe = .{ foe, 0, -1 } }, .what = .{
            .clods = .{ .n = 5, .up = 2.4, .out = 2, .grass = true },
        } },
        .{ .at = .{ tag, 0 }, .on = .{ .foe = .{ foe, 0, 0 } }, .what = .{ .dust = 14 } },
    };
}

/// the point in the earth: the flower opens under him
pub fn blooms(comptime tag: []const u8, comptime how: cane.Flower) [3]Fx {
    return .{
        .{ .at = .{ tag, 0 }, .on = .{ .feet = 3 }, .what = .{ .flower = how }, .behind = true },
        .{ .at = .{ tag, 2 }, .on = .{ .feet = 2 }, .what = .{ .dust = 22 }, .behind = true },
        .{ .at = .{ tag, 0 }, .on = .{ .feet = 2 }, .what = .{
            .clods = .{ .n = 7, .up = 3, .out = 2.8, .grass = true },
        } },
    };
}

pub fn taken_off(comptime tag: []const u8) [1]Fx {
    return .{.{ .at = .{ tag, 0 }, .on = .{ .feet = 0 }, .what = .{ .dust = 14 } }};
}

pub fn trodden(comptime tag: []const u8) Blow {
    return .{ .at = .{ tag, -1 }, .push = 0, .hurt = 13 };
}

pub fn thrown(comptime tag: []const u8, comptime late: i16, comptime push: f64) Blow {
    return .{ .at = .{ tag, late }, .push = push, .up = 2.6, .held = false };
}

pub fn shoved(comptime tag: []const u8, comptime late: i16, comptime push: f64) Blow {
    return .{ .at = .{ tag, late }, .push = push, .hurt = 16, .held = false };
}
