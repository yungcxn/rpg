//! the Colony's beads at rest: each swims after its place round him on a spring of its own

const Swims = @This();

const std = @import("std");
const trig = @import("engine:trig.zig");
const form_pack = @import("form_pack");
const BeadLine = @import("../../../fight/form/alien/BeadLine.zig");

/// by the bead's id
all: [BeadLine.most]Swim = @splat(.{}),
/// px he went in the last frame, and where he was
speed: f32 = 0,
feet: [2]f32 = .{ 0, 0 },

pub const Swim = struct {
    /// px in the world, and over it
    at: [2]f32 = .{ 0, 0 },
    up: f32 = 0,
    was: [3]f32 = .{ 0, 0, 0 },
    /// px a frame across and up
    way: [2]f32 = .{ 0, 0 },
    /// degrees its back end hangs under its front
    leans: f32 = 0,
    /// of 1: how loose the oldest hangs
    loose: f32 = 0,
    /// frames it is still awake after it joined
    fresh: u8 = 0,
    known: bool = false,
    /// it is in the first one
    inside: bool = false,

    pub fn puts(self: *Swim, at: [2]f32, up: f32) void {
        self.at = at;
        self.up = up;
        self.was = .{ at[0], at[1], up };
        self.known = true;
    }

    /// half way between two frames every other tick
    pub fn shown(self: *const Swim, tick: u32) [3]f32 {
        const now = [3]f32{ self.at[0], self.at[1], self.up };
        if (tick % 2 == 1) return now;
        var out: [3]f32 = undefined;
        for (&out, now, self.was) |*own, a, b| own.* = (a + b) / 2;
        return out;
    }
};

/// him as the line hangs round him
pub const Him = struct {
    level: u2,
    facing: form_pack.Facing,
    flip: bool,
    feet: [2]f32,
    /// px his body is off the ground
    lift: f32 = 0,
    /// frames of two ticks
    clock: u32,
};

const sides = [_][]const [2]f32{
    &.{ .{ 23, 15 }, .{ -20, 24 }, .{ -31, 15 } },
    &.{ .{ 24, 16 }, .{ -19, 26 }, .{ -31, 29 }, .{ -41, 22 }, .{ -44, 9 } },
    &.{
        .{ 27, 16 },  .{ -20, 25 }, .{ -31, 32 }, .{ -41, 30 },
        .{ -47, 20 }, .{ -44, 8 },  .{ -31, 6 },
    },
};
const shifts = [_]f32{ 2, 2, 4 };
const fronts = [_][2]f32{
    .{ -15, 9 }, .{ 15, 30 }, .{ 26, 35 }, .{ 37, 29 }, .{ 41, 17 }, .{ 34, 6 }, .{ 22, 3 },
};

/// where the bead at `place` of the line wants to hang, px off his feet and its height; `speed`
/// px a frame he goes across
pub fn slot(him: Him, place: usize, speed: f32) [3]f32 {
    const nth: f32 = @floatFromInt(place);
    const clock: f32 = @floatFromInt(him.clock);
    const first = place == 0;
    const sways: f32 = if (first) 0.8 else 1.2;
    const lags: f32 = @min(nth, 5);
    const shift = shifts[him.level - 1];
    const own = switch (him.facing) {
        .right => sides[him.level - 1][@min(place, sides[him.level - 1].len - 1)],
        .down, .up => fronts[place],
    };
    const side: f32 = if (him.facing == .right and him.flip) -1 else 1;
    const across = switch (him.facing) {
        .right => own[0] - shift,
        .down, .up => own[0] + if (first) 0 else shift,
    };
    var x = side * across - speed * lags + wave(trig.cos(clock * 0.1 - nth * 0.8)) * sways;
    var up = @max(5, own[1] + him.lift * 0.6 + wave(trig.sin(clock * 0.12 - nth * 0.9)) * sways);
    const before: f32 = if (first != (him.facing == .up)) 1 else -1;
    switch (him.facing) {
        // from behind it hangs ahead of him, over his left; the line clear of his float
        .up => if (first) {
            x -= 6;
            up += 22;
        } else {
            x += 6;
        },
        // while he runs or flies it goes low and ahead of him, never before his face
        .right => if (first) {
            const fast = @max(0, @min(1, (@abs(speed) - 0.8) / 1.6));
            const share = @max(fast, @min(1, him.lift / 4));
            x += speed * 2.6 * share;
            up = @max(5, up - 8 * share);
        },
        .down => {},
    }
    return .{ x, before, up };
}

fn wave(of: f64) f32 {
    return @floatCast(of);
}

/// the next frame: every second tick
pub fn step(self: *Swims, him: Him, line: *const BeadLine) void {
    self.speed = std.math.clamp(him.feet[0] - self.feet[0], -6, 6);
    self.feet = him.feet;
    const oldest = if (line.n == BeadLine.holds[him.level - 1]) line.oldest() else null;
    for (line.beads(), 0..) |bead, place| {
        const own = &self.all[bead.id];
        const wants = slot(him, place, self.speed);
        const to = [2]f32{ him.feet[0] + wants[0], him.feet[1] + wants[1] };
        if (!own.known or @abs(to[0] - own.at[0]) + @abs(to[1] - own.at[1]) > loses) {
            own.* = .{};
            own.puts(to, wants[2]);
        }
        own.was = .{ own.at[0], own.at[1], own.up };
        const pull = 0.24 - 0.014 * @as(f32, @floatFromInt(place));
        own.way[0] = tamed(own.way[0] + (to[0] - own.at[0]) * pull);
        own.way[1] = tamed(own.way[1] + (wants[2] - own.up) * pull);
        own.at[0] += own.way[0];
        own.up = @max(3, own.up + own.way[1]);
        own.at[1] += std.math.clamp((to[1] - own.at[1]) * 0.4, -most_down, most_down);
        own.leans += (std.math.clamp(-4 * own.way[1], -30, 30) - own.leans) * 0.3;
        const hangs: f32 = if (oldest == place and place > 0) 0.12 else -0.25;
        own.loose = std.math.clamp(own.loose + hangs, 0, 1);
        own.fresh -|= 1;
    }
}
// px from its place at which it is there at once: a door, a fall
const loses = 220;
// it keeps up with him down the field too
const most_down = 6;

fn tamed(way: f32) f32 {
    return std.math.clamp(way * 0.6, -9, 9);
}

/// px the oldest has come down on its thread
pub fn drop(own: *const Swim) f32 {
    return @min(9, @max(0, own.up - 13)) * own.loose;
}

test "colony line: its places lie as in the picked scenes" {
    const t = std.testing;
    // agent/scratch/alien/colony_game/pen.txt slots
    const Case = struct { him: Him, speed: f32, place: usize, wanted: [3]f32 };
    const right: Him = .{
        .level = 1,
        .facing = .right,
        .flip = false,
        .feet = .{ 0, 0 },
        .clock = 0,
    };
    var left = right;
    left.flip = true;
    left.clock = 9;
    var down = right;
    down.facing = .down;
    down.clock = 4;
    var up = down;
    up.facing = .up;
    var third = right;
    third.level = 3;
    third.clock = 21;
    third.lift = 8;
    for ([_]Case{
        .{ .him = right, .speed = 0, .place = 0, .wanted = .{ 21.8, 1, 15 } },
        .{ .him = right, .speed = 0, .place = 2, .wanted = .{ -33.035, -1, 13.831 } },
        .{ .him = left, .speed = -4, .place = 0, .wanted = .{ -30.903, 1, 7.706 } },
        .{ .him = left, .speed = -4, .place = 1, .wanted = .{ 27.194, -1, 24.215 } },
        .{ .him = down, .speed = 0, .place = 0, .wanted = .{ -14.263, 1, 9.369 } },
        .{ .him = down, .speed = 0, .place = 1, .wanted = .{ 18.105, -1, 29.511 } },
        .{ .him = up, .speed = 0, .place = 0, .wanted = .{ -20.263, -1, 31.369 } },
        .{ .him = up, .speed = 0, .place = 2, .wanted = .{ 34.435, 1, 33.838 } },
        .{ .him = third, .speed = 3, .place = 6, .wanted = .{ -51.085, -1, 10.49 } },
    }) |case| {
        const got = slot(case.him, case.place, case.speed);
        for (got, case.wanted) |own, want| try t.expectApproxEqAbs(want, own, 0.002);
    }
}
