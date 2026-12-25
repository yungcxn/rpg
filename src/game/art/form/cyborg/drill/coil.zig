//! the coils of a spin under a foe, the one a bump takes, what it scores into the grass

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const Scratch = @import("../Scratch.zig");
const cyborg_ink = @import("../ink.zig");
const thread = @import("thread.zig");

const Color = palette.Color;
const float = cyborg_ink.float;
const noise = cyborg_ink.noise;

/// px of a coil's height
const step = 4;

pub const Coils = struct {
    // its feet
    at: [2]f64,
    stacks: usize,
    // radians it has turned
    turn: f64,
    // frames since they were laid, since the topmost began to run
    wound: usize,
    stack_age: usize,
    // px from its middle to the lowest coil
    root: f64,
    floor: f64,
};

/// one flat above the other: a small foe stands on them as on a top and sinks with each that is
/// lost; the lowest is the last
pub fn coils(pen: anytype, scratch: *Scratch, foe: Coils, side: thread.Side) void {
    const foot = foe.at[1] + 1;
    const floor = foe.floor;
    for (0..foe.stacks) |k| {
        if (foe.wound < k * 2) continue;
        const born = float(foe.wound - k * 2);
        const old = std.math.clamp((float(foe.stack_age) - 40) / 20, 0, 1);
        const worn = if (k + 1 == foe.stacks) old else 0;
        const r = (foe.root + 2.6 * float(k)) * (1 + 0.5 * @max(0, 1 - born / 4));
        const span = 5.7 * (1 - worn) * @min(1, (born + 1) / 4);
        const way = foe.turn * 1.35 + float(k) * 2.2;
        const x = foe.at[0] + 0.4 * float(k) * trig.sin(foe.turn * 0.5);
        var s: f64 = 0;
        while (s < span) : (s += 0.04) {
            const a = way - s;
            const high = trig.sin(a);
            if ((high < 0) != (side == .behind)) continue;
            const part = s / span;
            const tone = thread.tier(part, &.{ 0.28, 0.7 });
            const y = foot - 2 - step * float(k) + high * r * 0.26;
            const thick: f64 = if (part < 0.75 and side == .front) 2 else 1;
            const color = thread.threads[k][tone];
            thread.blot(scratch, x + trig.cos(a) * r, y, thick, color, floor);
        }
    }
    scratch.lay(pen, .ink, floor);
}

pub const bump_frames = thread.chip_frames;
const broken_frames = 9;

/// two that touch: a short turned star between them in the colour of the coil that is lost, and
/// that coil flies open and breaks; `left` what both go on with
pub fn bump(pen: anytype, scratch: *Scratch, at: [2]f64, age: usize, how: Bump) void {
    const middle = [2]f64{ at[0], at[1] - 9 };
    if (how.left) |left| {
        const lost = thread.threads[@min(2, left)];
        broken(pen, scratch, .{ at[0], at[1] - 3 }, age, .{
            .ramp = lost,
            .seed = how.seed,
            .floor = how.floor,
        });
        thread.pinwheel(pen, scratch, middle, age, .{
            .size = 10,
            .ramp = lost,
            .blades = 5,
            .seed = how.seed,
            .way = if (how.seed % 2 == 0) 1 else -1,
            .floor = how.floor,
        });
    }
    thread.chips(pen, middle, age, .{
        .level = how.level,
        .aim = -90,
        .seed = how.seed * 7,
        .ground = how.ground,
    });
}

/// null left: no coil was lost; ground: where its chips lie, floor: the world's line
pub const Bump = struct { left: ?usize, level: usize, seed: usize, ground: f64, floor: f64 };

const Broken = struct { ramp: [4]Color, seed: usize, floor: f64 };

const opens = blk: {
    var out: [broken_frames]f64 = undefined;
    for (&out, 0..) |*r, age| r.* = 9 + 15 * (1 - std.math.pow(f64, 0.72, float(age) + 1));
    break :blk out;
};

// it flies open flat over the grass, in four arcs that shorten
fn broken(pen: anytype, scratch: *Scratch, at: [2]f64, age: usize, how: Broken) void {
    if (age >= broken_frames) return;
    const now = float(age);
    const r = opens[age];
    const long = 62 * (1 - now / 9);
    for (0..4) |k| {
        const from = float(k) * 90 + 30 * noise(k + how.seed, 6) + now * 11;
        var a: f64 = 0;
        while (a < long) : (a += 2) {
            const p = cyborg_ink.polar(.{ 0, 0 }, from + a, r + 2 * float(k % 2));
            const tone: usize = if (a > long * 0.6) 0 else 1;
            const thick: f64 = if (age < 5) 2 else 1;
            const cooled = how.ramp[@min(3, tone + age / 4)];
            thread.blot(scratch, at[0] + p[0], at[1] + p[1] * 0.42, thick, cooled, how.floor);
        }
    }
    scratch.lay(pen, .ink, how.floor);
}

/// a stroke it scored into the grass from `a` to `b`, `at` when (frames)
pub fn groove(pen: anytype, a: [2]f64, b: [2]f64, age: usize, at: usize, stacks: usize) void {
    const n: usize = @intFromFloat(@max(0, a[0]));
    if (noise(n, at) * 34 < float(age) - 12) return;
    const grass = cyborg_ink.in_light(pen, &.{});
    if (age < 4) {
        cyborg_ink.line(pen, a[0], a[1] + 1, b[0], b[1] + 1, &.{thread.threads[stacks - 1][1]});
    } else cyborg_ink.line(grass, a[0], a[1] + 1, b[0], b[1] + 1, &.{.wine});
    if (noise(at, 3) > 0.7 and age > 5) grass.put(a[0], a[1], .lime);
}
