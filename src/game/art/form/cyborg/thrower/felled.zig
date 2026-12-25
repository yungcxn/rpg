//! the tower of foes comes down: its crescent, the seam it strikes, its weight on him

const std = @import("std");
const palette = @import("palette");
const cyborg_ink = @import("../ink.zig");
const debris = @import("debris.zig");
const swept = @import("swept.zig");

const Color = palette.Color;
const float = cyborg_ink.float;
const noise = cyborg_ink.noise;

/// frames it takes to fall, and the crescent begins so long after he let go
pub const falls = 9;
pub const sweep_from = 3;
/// frames the seam stays in the grass
pub const seam_frames = 34;

/// the wide crescent the top of the tower draws as it comes down; `far` px from him to its tip
pub fn sweep(pen: anytype, about: [2]f64, far: f64, age: usize, how: struct {
    level: usize,
    axes: [2][2]f64 = .{ .{ 1, 0 }, .{ 0, 1 } },
    leaf: f64 = 0,
}) void {
    const done = @min(1, float(age + 1) / 6);
    const high = 24 + 5 * float(how.level);
    swept.swing(pen, about, .{
        .r = .{ far, high },
        .from = -1.45,
        .to = -1.45 + 1.4 * done * done,
        .wide = 6 + 4 * float(how.level),
        .ramp = swept.accents[how.level - 1],
        .seed = how.level,
        .axes = how.axes,
        .leaf = how.leaf,
    }, age -| 6, .all);
}

/// from `base`, `long` px along `along` on the ground, one px long, along an axis of the screen
pub const Seam = struct {
    base: [2]f64,
    along: [2]f64 = .{ 1, 0 },
    long: f64,
    level: usize,

    /// `d` px along it, `aside` px beside it
    fn spot(seam: Seam, d: f64, aside: f64) [2]f64 {
        const along = seam.along;
        return .{
            seam.base[0] + d * along[0] + aside * @abs(along[1]),
            seam.base[1] + d * along[1] + aside * @abs(along[0]),
        };
    }
};

/// the whole length strikes at once: a broken seam in the grass, dust to both ends, at the third
/// level the seam runs on past the tip and burns
pub fn fell(pen: anytype, seam: Seam, age: usize) void {
    if (age > seam_frames) return;
    const level = seam.level;
    const upright = seam.along[1] != 0;
    const far = seam.long + if (level == 3) @min(30, 6 * float(age)) else 0;
    const keep = 1.6 - float(age) / 24;
    const accent = swept.accents[level - 1];
    var d: f64 = -6;
    var k: usize = 0;
    while (d < far) : (d += 1) {
        k += 1;
        if (noise(k / 3, 4) > keep) continue;
        const bent = @round(2.4 * (noise(k / 4, 7) - 0.5));
        const x, const y = seam.spot(d, bent);
        pen.put(x, y, .ink);
        const beside: Color = if (age < 6) accent[1] else .wine;
        if (upright) pen.put(x + 1, y, beside) else pen.put(x, y + 1, beside);
        if (k % 9 != 0) continue;
        const aside: f64 = if (k % 2 == 0) 4 else -3;
        const end = seam.spot(d + 3, bent + aside);
        cyborg_ink.line(pen, x, y, end[0], end[1], &.{.wine});
    }
    const ground = seam.base[1];
    const tip = seam.spot(seam.long, 0);
    if (age < 8) for (0..level + 2) |n| {
        // spikes of earth and light stand up along the seam, the tallest at the tip
        const at = seam.spot(seam.long * float(n + 1) / float(level + 2), 0);
        const long = (15 + 4 * float(level) + 4 * float(n)) * (1 - float(age) / 10);
        const aim = debris.up + if (upright) 0 else 0.35 * seam.along[0];
        debris.blade(pen, at, aim, long, 8, .ink);
        debris.blade(pen, at, aim, long - 1, 6, accent[2]);
        debris.blade(pen, at, aim, long * 0.7, 3.4, accent[0]);
    };
    const way: f64 = if (upright) 1 else seam.along[0];
    debris.puff(pen, age, .{ seam.base[0], ground + 1 }, 5, .{
        .ground = ground,
        .push = -2 * way,
        .size = 3,
    });
    const beyond = seam.spot(seam.long + 4, 0);
    debris.puff(pen, age, .{ beyond[0], beyond[1] + 1 }, 8, .{
        .ground = tip[1],
        .push = 2.6 * way,
        .size = 3 + float(level),
    });
}

const flank_px = 11;
const flank_frames = 8;

/// seen along its length: where each body lands earth and light go out from under it to both sides
pub fn flanks(pen: anytype, at: [2]f64, age: usize, level: usize) void {
    if (age >= flank_frames) return;
    const accent = swept.accents[level - 1];
    const left = 1 - float(age) / flank_frames;
    const long = (12 + 3 * float(level)) * left;
    for ([2]f64{ 0, std.math.pi }, [2]f64{ 1, -1 }) |aim, way| {
        const root: [2]f64 = .{ at[0] + way * (flank_px + float(age)), at[1] };
        const rises = aim - way * 0.5;
        debris.blade(pen, root, rises, long, 6, .ink);
        debris.blade(pen, root, rises, long - 1, 4.4, accent[2]);
        debris.blade(pen, root, rises, long * 0.7, 2.6, accent[0]);
        cyborg_ink.clods(pen, root, age, level * 5 + @as(usize, @intFromBool(way > 0)), .{
            .ground = at[1] + 2,
            .n = 3,
            .up = 1.8,
            .lean = way,
            .grass = true,
        });
    }
}

/// the air at both sides of the tip as it goes over, from `tip` back to where it came from
pub fn rush(pen: anytype, tip: [2]f64, back: f64, age: usize, level: usize) void {
    const accent = swept.accents[level - 1];
    const left = if (age < 6) 1 else 1 - float(age - 5) / 5;
    if (left <= 0) return;
    const long = @min(1, float(age + 1) / 4) * (22 + 5 * float(level)) * left;
    for ([2]f64{ -1, 1 }) |way| {
        const root: [2]f64 = .{ tip[0] + way * (flank_px + 2), tip[1] };
        const aim = back - way * 0.18 * std.math.sign(back);
        debris.blade(pen, root, aim, long, 7, accent[2]);
        debris.blade(pen, root, aim, long * 0.8, 4.6, accent[1]);
        debris.blade(pen, root, aim, long * 0.5, 2.4, accent[0]);
    }
}

/// what comes down darkens the grass under it, `near` 0 to 1
pub fn shades(pen: anytype, at: [2]f64, near: f64) void {
    cyborg_ink.oval(pen, at[0], at[1], 6 + 8 * near, 2 + 3 * near, .navy, 1);
}

/// fire along the seam of the third level
pub fn burns(pen: anytype, seam: Seam, age: usize) void {
    if (age > seam_frames or seam.level < 3) return;
    const far = seam.long + @min(30, 6 * float(age));
    for (0..9) |n| {
        const at = seam.spot(far * float(n) / 8, 0);
        const long = (5 + 9 * noise(n, age / 3)) * (1 - float(age) / seam_frames);
        debris.tongue(pen, .{ at[0], at[1] + 1 + float(n % 2) }, debris.up + 0.15, long);
    }
}

/// the weight goes through him into the grass at both his feet
pub fn strain(pen: anytype, at: [2]f64, age: usize, level: usize) void {
    const step = age % 12;
    for ([2]f64{ -1, 1 }, 0..) |way, side| {
        const from = at[0] + way * 6;
        const to = from + way * (2 + float(step) / 3);
        const earth = cyborg_ink.in_light(pen, &.{});
        cyborg_ink.line(earth, from, at[1] + 1, to, at[1] + 2, &.{.wine});
        if (step < 7) cyborg_ink.clods(pen, .{ from, at[1] }, step, age / 12 * 7 + side, .{
            .ground = at[1],
            .n = level,
            .up = 1.6,
            .lean = way * 0.7,
            .grass = true,
            .rest = 3,
        });
    }
}
