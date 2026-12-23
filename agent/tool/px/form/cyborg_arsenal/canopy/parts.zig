//! the beats and effects the umbrella's strips share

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

/// slow steps behind the open cloth, slack by now; `go` px each, back is minus
pub fn strolls(comptime n: usize, comptime go: f64) [n]Beat {
    var out: [n]Beat = undefined;
    for (&out, 0..) |*beat, k| beat.* = .{
        .f = ([4]u8{ 6, 18, 7, 19 })[k % 4],
        .hold = 3,
        .go = go,
        .aim = -6,
        .out = null,
        .mood = .slack,
    };
    return out;
}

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

pub fn thrown(comptime tag: []const u8, comptime late: i16, comptime push: f64) Blow {
    return .{ .at = .{ tag, late }, .push = push, .up = 2.6, .held = false };
}

/// heavy pressed: the cloth snaps open and is taut for a sixth of a second
pub fn snap(comptime tag: []const u8) [2]Beat {
    return .{
        .{ .f = 5, .hold = 5, .aim = -6, .open = 1, .full = 0.5, .mood = .taut, .tag = tag },
        .{ .f = 5, .hold = 3, .full = 0, .mood = .slack },
    };
}

/// light pressed as he holds: a twirl, taut again for a sixth, then slack for a third
pub fn twirl(comptime tag: []const u8) [2]Beat {
    return .{
        .{ .f = 5, .hold = 5, .aim = -6, .spin = 0.42, .full = 0.5, .mood = .taut, .tag = tag },
        .{ .f = 5, .hold = 10, .spin = 0.02, .full = 0, .mood = .slack },
    };
}

/// a blow on the slack cloth: only stopped, he is thrown back on his heels
pub fn thrown_back(comptime tag: []const u8, comptime go: f64) [1]Beat {
    return .{.{ .f = 17, .hold = 9, .go = go, .out = .quart, .mood = .slack, .tag = tag }};
}

/// he lets go: the cloth claps shut, the drops run to the tip, he leans into the shot
pub fn lets_go(comptime tag: []const u8, comptime hold: u8, comptime back: bool) [2]Beat {
    const aim: f64 = if (back) -180 else 0;
    return .{
        .{ .f = 1, .hold = 5, .go = -2, .aim = aim, .open = 0, .flip = back },
        .{
            .f = 2,
            .hold = hold,
            .go = if (back) -8 else 8,
            .out = .quart,
            .aim = aim,
            .flip = back,
            .tag = tag,
        },
    };
}

/// a drop straight off the tip into `foe`
pub fn shot(comptime tag: []const u8, comptime late: i16, comptime foe: usize) [3]Fx {
    return [_]Fx{.{ .at = .{ tag, late }, .what = .{ .drop = .{ foe, 5, 0, 1.4 } } }} ++
        hit(.{ tag, late + 5 }, foe, 9, true);
}
