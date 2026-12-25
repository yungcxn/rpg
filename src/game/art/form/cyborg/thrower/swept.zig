//! the air behind a foe he swings, and what its shell scratches into the grass

const std = @import("std");
const trig = @import("engine:trig.zig");
const palette = @import("palette");
const cyborg_ink = @import("../ink.zig");

const Color = palette.Color;
const float = cyborg_ink.float;
const noise = cyborg_ink.noise;

const air = [4]Color{ .snow, .sand, .orange, .rust };
const gilt = [4]Color{ .snow, .sand, .pink, .purple };
const fire = [4]Color{ .snow, .sand, .orange, .red };
/// the light of a level's blows
pub const accents = [3]*const [4]Color{ &air, &gilt, &fire };

pub const Arc = struct {
    r: [2]f64,
    // radians, 0 ahead
    from: f64,
    to: f64,
    wide: f64,
    ramp: []const Color,
    seed: usize = 1,
    // where ahead and where down of its round lie on the screen
    axes: [2][2]f64 = .{ .{ 1, 0 }, .{ 0, 1 } },
    // px across for a px of its breadth: seen from its edge it would be a line
    leaf: f64 = 0,
};

/// frames until it is gone
pub const frames = 7;
const lanes = 7;

/// blunt and white where the body is, strands that thin out to the start; eaten from the start as
/// it ages. `half` draws only the part behind or before him
pub fn swing(
    pen: anytype,
    about: [2]f64,
    own: Arc,
    age: usize,
    half: enum { all, back, front },
) void {
    // its last end would be a bare block
    if (age >= frames) return;
    const gone = float(age) / 9;
    const ahead, const down = own.axes;
    const long = @abs(own.to - own.from);
    const steps: usize = @intFromFloat(@max(8, long * (own.r[0] + own.r[1])));
    for (0..steps) |k| {
        const u = float(k) / float(steps);
        if (u < gone) continue;
        const a = own.from + (own.to - own.from) * u;
        const cos = trig.cos(a);
        const sin = trig.sin(a);
        const behind = cos * ahead[1] + sin * down[1] < 0;
        if (half != .all and behind != (half == .back)) continue;
        const wide = own.wide * (0.12 + 0.88 * u) * (1 - gone * 0.7);
        var s = -wide / 2;
        while (s <= wide / 2) : (s += 0.5) {
            const lane: usize = @intFromFloat(@floor((s / own.wide + 0.5) * lanes));
            if (noise(lane, own.seed) * 0.7 > u + 0.15 - gone * 0.5) continue;
            const edge = @abs(s) / @max(1, own.wide) * 1.7 + (1 - u) * 1.0 + gone * 0.7;
            const tone: usize = @intFromFloat(@min(float(own.ramp.len - 1), edge * 2.1));
            const out = cos * (own.r[0] + s);
            const under = sin * (own.r[1] + s);
            const x = about[0] + out * ahead[0] + under * down[0] + s * own.leaf;
            pen.put(x, about[1] + out * ahead[1] + under * down[1], own.ramp[tone]);
        }
    }
}

/// frames until the grass has closed over a furrow
const furrow_frames = 52;
const between = 3;

pub const Furrow = struct { age: usize, lines: usize = 2 };

/// furrows where a shell or his fingertips went, level with the screen, hot at first; `from` to
/// `to` in px of x at the world's line `ground`
pub fn furrows(on: anytype, from: f64, to: f64, ground: f64, how: Furrow) void {
    if (how.age > furrow_frames) return;
    const pen = cyborg_ink.in_light(on, &.{ .sand, .orange });
    const long = (to - from) * @min(1, float(how.age + 1) / 5);
    for (0..how.lines) |k| {
        const y = ground - 2 + float(k * between);
        var d: f64 = float(k * 5);
        while (d < @abs(long) - float(k * 3)) : (d += 1) {
            const cell: usize = @intFromFloat(d / 3);
            scratched(pen, .{ from + d * std.math.sign(long), y }, cell, k, how.age);
        }
    }
}

/// the same a px at a time, for a way that bends: `far` px along it, `upright` up the screen
pub fn furrow(on: anytype, at: [2]f64, far: usize, age: usize, upright: bool) void {
    if (age > furrow_frames) return;
    const pen = cyborg_ink.in_light(on, &.{ .sand, .orange });
    for (0..2) |k| {
        const aside = float(k * between) - 1;
        const x = if (upright) at[0] + aside else at[0];
        scratched(pen, .{ x, if (upright) at[1] else at[1] + aside }, far / 3, k, age);
    }
}

fn scratched(pen: anytype, at: [2]f64, cell: usize, line: usize, age: usize) void {
    if (noise(cell, line) > @min(0.8, 1.6 - float(age) / 32)) return;
    // the near end cools last
    const hot = age < 9 + @min(cell, 40) / 5;
    const warm: Color = if (hot) .orange else .wine;
    pen.put(at[0], at[1], if (hot and age < 5) .sand else warm);
    if (cell % 2 == 0) pen.put(at[0], at[1] - 1, if (hot) .rust else .lime);
}
