//! the wall of light only the cyborg passes: rows of his violet between two of his forearms

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("ink.zig");
const post = @import("holo/post.zig");

const Color = palette.Color;
const float = cyborg_ink.float;
const noise = cyborg_ink.noise;

/// px from its middle to the middle of a post
const post_out = 28;
/// px its light stands over the ground
pub const high = 37;
const low = 3;
const half = post_out - post.half_wide - 1;

/// ticks a ripple runs, a passage's motes fly
pub const ripple_ticks = 44;

pub const Look = struct {
    /// ticks it has shone
    clock: u32 = 0,
    /// 0 to 1: how well it knows who comes
    knows: f64 = 0,
    /// 0 to 1: how far it has opened round him
    open: f64 = 0,
    /// 0 to 1: how hard another leans on it
    pressed: f64 = 0,
    /// px off its foot, the soles of whoever is at it
    him: [2]f64 = .{ 0, 0 },
    ripple: ?Ripple = null,
};

pub const Ripple = struct {
    /// px off its middle, where it was met
    at: f64,
    age: u16,
    /// he went through: 1 down the field, -1 up it; 0 it held somebody
    way: f64,
};

/// both posts, left and right of the px `foot`; `sees` as `Look.knows`
pub fn posts(pen: anytype, foot: [2]f64, knows: f64, clock: u32) void {
    for ([_]f64{ -post_out, post_out }) |out| {
        post.draw(pen, .{ foot[0] + out, foot[1] }, .{
            .knows = knows,
            .clock = clock,
            .grown = out < 0,
        });
    }
}

pub fn light(pen: anytype, foot: [2]f64, look: *const Look) void {
    var up: i32 = low;
    while (up <= high) : (up += 1) {
        var x: i32 = -half;
        while (x <= half) : (x += 1) {
            const color = at(look, x, up) orelse continue;
            pen.put(foot[0] + float(x), foot[1] - float(up), color);
        }
    }
    if (look.ripple) |ripple| if (ripple.way != 0) motes(pen, foot, ripple);
}

// the colors a row burns in, the dimmest first
const burns = [_]Color{ .purple, .pink, .peach, .snow };

fn at(look: *const Look, x: i32, up: i32) ?Color {
    const from_him = around(look, x, up);
    const row = is_row(look, up);
    // every second px, a row lower the other ones
    const mesh = @mod(x + up, 2) == 0;
    // he is in it: nothing of it lies on him, its rows end in bright tips round him
    if (look.open > 0) {
        const hole = from_him / look.open;
        if (hole < 1) return null;
        if (hole < 1.5 and row) return if (hole < 1.22) .snow else .peach;
        if (hole < 1.13 and mesh) return .pink;
    }

    var heat: i32 = if (row) 0 else -1;
    if (x == -half or x == half) heat = 1;
    if (up == high) heat = 1;
    if (heat == 0 and falters(look, x, up)) return null;
    if (sheen(look, up)) heat += 1;
    if (look.ripple) |ripple| if (washes(ripple, x, up)) {
        if (row or mesh) heat += 2;
    };
    // another leans on it: it stands against him as hard as glass
    if (look.pressed > 0 and look.open == 0) {
        const near = from_him / (0.55 + 0.75 * look.pressed);
        if (near < 1) {
            if (row or mesh) return if (near > 0.82) .peach else .red;
        }
    }
    if (heat < 0) return null;
    return burns[@intCast(@min(heat, burns.len - 1))];
}

// his body stands 26 px high over his soles
fn around(look: *const Look, x: i32, up: i32) f64 {
    const across = (float(x) - look.him[0]) / 10;
    const over = (float(up) + look.him[1] - 13) / 18;
    return trig.hypot(across, over);
}

// every third row burns, all of them climb slowly
fn is_row(look: *const Look, up: i32) bool {
    return @mod(up - @as(i32, @intCast(look.clock / row_ticks % 3)), 3) == 0;
}
const row_ticks = 9;

// a stretch of a row goes out for a moment, as in an old lamp
fn falters(look: *const Look, x: i32, up: i32) bool {
    const stretch: usize = @intCast(@divFloor(x + half, 6));
    const roll = noise(look.clock / 7 * 64 + @as(usize, @intCast(up)), stretch);
    return roll < 0.05;
}

// a brighter band runs up it, then a rest
fn sheen(look: *const Look, up: i32) bool {
    const head: i32 = @intCast(look.clock / 2 % (high * 3));
    const under = head - up;
    return under >= 0 and under < 4 and (under > 0 or is_row(look, up));
}

fn washes(ripple: Ripple, x: i32, up: i32) bool {
    if (ripple.age >= ripple_ticks) return false;
    const far = trig.hypot(float(x) - ripple.at, (float(up) - 14) * 0.8);
    const front = 4 + float(ripple.age) * 1.35;
    const thick = 4 - 3 * float(ripple.age) / ripple_ticks;
    return @abs(far - front) < thick;
}

const motes_most = 14;

// crumbs of it go along with him and rise out of sight
fn motes(pen: anytype, foot: [2]f64, ripple: Ripple) void {
    for (0..motes_most) |nth| {
        const life = 16 + 26 * noise(nth, 1);
        const age = float(ripple.age);
        if (age >= life) continue;
        const share = age / life;
        // beside him, never on him
        const side: f64 = if (nth % 2 == 0) -1 else 1;
        const x = ripple.at + side * (9 + 4 * noise(nth, 2) + 3 * share);
        const up = 4 + 24 * noise(nth, 3) + 6 * share * share;
        const along = ripple.way * (4 + 13 * noise(nth, 4)) * share * (2 - share);
        const color = burns[burns.len - 1 - @as(usize, @intFromFloat(share * burns.len))];
        const spot = [2]f64{ foot[0] + x, foot[1] - up + along };
        pen.put(spot[0], spot[1], color);
        // a dash as it tears off
        if (share < 0.45) pen.put(spot[0], spot[1] - ripple.way, color);
    }
}

const Tally = struct {
    n: usize = 0,
    colors: std.EnumSet(Color) = .empty,
    hole: usize = 0,

    pub fn put(tally: *Tally, x: f64, y: f64, color: Color) void {
        tally.n += 1;
        tally.colors.insert(color);
        if (@abs(x) < 5 and @abs(y + 13) < 9) tally.hole += 1;
    }
};

test "one sees through it, it opens round him and burns red against another" {
    const t = std.testing;
    const whole = (2 * half + 1) * (high - low + 1);
    for (0..400) |clock| {
        var shut: Tally = .{};
        light(&shut, .{ 0, 0 }, &.{ .clock = @intCast(clock) });
        try t.expect(shut.n > whole / 4 and shut.n < whole * 6 / 10);
        try t.expect(!shut.colors.contains(.red) and shut.hole > 0);
        var lets: Tally = .{};
        light(&lets, .{ 0, 0 }, &.{ .clock = @intCast(clock), .knows = 1, .open = 1 });
        try t.expectEqual(0, lets.hole);
        try t.expect(lets.colors.contains(.snow));
        var holds: Tally = .{};
        light(&holds, .{ 0, 0 }, &.{ .clock = @intCast(clock), .pressed = 1 });
        try t.expect(holds.colors.contains(.red) and holds.n > shut.n);
    }
}

test {
    _ = post;
}
