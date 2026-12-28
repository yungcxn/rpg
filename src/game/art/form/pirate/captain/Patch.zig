//! the patch of low red fire his ship's guns look at: it lights where it comes, cools where it left

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const number = @import("../../../base/number.zig");
const cyborg_ink = @import("../../cyborg/ink.zig");
const crumbs = @import("../gun/piece/crumbs.zig");
const PxSum = @import("../gun/piece/PxSum.zig");
const soft = @import("../gun/piece/soft.zig");
const tongue = @import("../gun/piece/tongue.zig");
const PoleFires = @import("PoleFires.zig");
const flakes = @import("flakes.zig");
const Color = palette.Color;

/// px across by the salvo it waits for: 14, 20, 27
pub const radii = [3]f64{ 14, 20, 27 };
/// what a strip frame takes of its heat, in hundredths; whole is 100
const cools = 11;
const warms = 25;
const least_lit = 50;

const columns = 128;
const rows = 64;
const flat = 0.46;
const ember = [4]Color{ .sand, .orange, .red, .wine };

const Ember = struct { at: [2]f64, age: u32, seed: u32 };
const embers_most = 5;
const ember_every = 4;
const ember_life = 16;

at: [2]f64,
level: u2,
speed: [2]f64 = .{ 0, 0 },
radius: f64 = 6,
/// it grows to this
wants: f64 = radii[0],
/// false: it dies where it lies
lit: bool = true,
t: u32 = 0,
// how hot each px of the ground is; the grid goes round, what is lit is always smaller
hot: [rows][columns]u8 = @splat(@splat(0)),
embers: [embers_most]?Ember = @splat(null),

const Patch = @This();

pub fn init(at: [2]f64, level: u2) Patch {
    return .{ .at = at, .level = level };
}

/// `stick` -1 to 1 along x and y, a strip frame: it glides after it
pub fn steer(patch: *Patch, stick: [2]f64) void {
    for (&patch.speed, stick, [2]f64{ 3.6, 2.1 }) |*speed, pushed, most|
        speed.* += (pushed * most - speed.*) * 0.34;
}

/// a strip frame; its middle stays between `low` and `high`
pub fn step(patch: *Patch, low: [2]f64, high: [2]f64) void {
    patch.t += 1;
    patch.radius += (patch.wants - patch.radius) * 0.2;
    for (&patch.at, patch.speed, low, high) |*at, speed, least, most|
        at.* = @max(least, @min(most, at.* + speed));
    if (patch.lit) patch.warm();
    // a px on the rim goes red: it is asked of its neighbors, so all cool first
    for (&patch.hot) |*row| {
        const whole: @Vector(columns, u8) = row.*;
        row.* = whole -| @as(@TypeOf(whole), @splat(cools));
    }
    for (&patch.embers) |*slot| if (slot.*) |*own| {
        own.age += 1;
        if (own.age >= ember_life) slot.* = null;
    };
    if (patch.lit and patch.t % ember_every == 0) patch.fly();
}

fn warm(patch: *Patch) void {
    const x0 = number.half_even(patch.at[0]);
    const y0 = number.half_even(patch.at[1]);
    const reach = number.half_even(patch.radius) + 6;
    const high = @floor(reach * 0.5) + 1;
    const per_px = 1 / patch.radius;
    var b = -high;
    while (b <= high) : (b += 1) {
        const down = b * per_px * (1.0 / flat);
        var ragged: soft.Row = .init((y0 + b) * 0.9, 11);
        var a = -reach;
        while (a <= reach) : (a += 1) {
            const across = a * per_px;
            const far = @sqrt(across * across + down * down) +
                (ragged.at((x0 + a) * 0.6) - 0.5) * 0.5;
            if (far >= 1) continue;
            const own = patch.cell(@intFromFloat(x0 + a), @intFromFloat(y0 + b));
            own.* = @min(100, @max(own.*, least_lit) + warms);
        }
    }
}

fn cell(patch: *Patch, x: i32, y: i32) *u8 {
    return &patch.hot[@intCast(@mod(y, rows))][@intCast(@mod(x, columns))];
}

fn at_px(patch: *const Patch, x: i32, y: i32) u8 {
    return patch.hot[@intCast(@mod(y, rows))][@intCast(@mod(x, columns))];
}

fn fly(patch: *Patch) void {
    const born = patch.t / ember_every;
    var rolls: number.Rolls = .init(born);
    const aside = rolls.between(-patch.radius, patch.radius) * 0.8;
    patch.embers[born % embers_most] = .{
        .at = .{ patch.at[0] + aside, patch.at[1] + rolls.between(-4, 4) },
        .age = 0,
        .seed = crumbs.part_seed(born, 1),
    };
}

/// the fire in the grass and the lit blades round it, flat on the ground; its green is the ground's
/// own shade, all else burns
pub fn draw(patch: *const Patch, pen: anytype) void {
    const shade = cyborg_ink.in_light(pen, &.{});
    const x0: i32 = @intFromFloat(number.half_even(patch.at[0]));
    const y0: i32 = @intFromFloat(number.half_even(patch.at[1]));
    const rises = cyborg_ink.float(patch.t) * 0.12;
    var y = y0 - rows / 2;
    while (y < y0 + rows / 2) : (y += 1) {
        const line: @Vector(columns, u8) = patch.hot[@intCast(@mod(y, rows))];
        if (@reduce(.Max, line) == 0) continue;
        var noise: soft.Row = .init(cyborg_ink.float(y) * 1.3 - rises, 5);
        var x = x0 - columns / 2;
        while (x < x0 + columns / 2) : (x += 1) {
            const own = patch.at_px(x, y);
            if (own == 0) continue;
            const color = patch.tone(x, y, own, noise.at(cyborg_ink.float(x) * 0.75));
            const put_on = if (color == .green) shade else pen;
            put_on.put(cyborg_ink.float(x), cyborg_ink.float(y), color);
        }
    }
    if (patch.lit) patch.blades(pen);
}

fn tone(patch: *const Patch, x: i32, y: i32, own: u8, noise: f64) Color {
    if (own > 50) {
        const near = [4]u8{
            patch.at_px(x + 1, y), patch.at_px(x - 1, y),
            patch.at_px(x, y + 1), patch.at_px(x, y - 1),
        };
        if (@min(near[0], near[1], near[2], near[3]) == 0)
            return if (noise > 0.4) .orange else .red;
        if (own > 60 and noise > 0.74) return .sand;
        if (noise > 0.6) return .orange;
    }
    if (own > 30) return if (noise > 0.36) .red else .wine;
    return if (noise > 0.5) .wine else .green;
}

const blade_count = 26;

// so its edge is seen past coils and foes
fn blades(patch: *const Patch, pen: anytype) void {
    for (0..blade_count) |i| {
        const own: i32 = @intCast(i);
        const turn = (cyborg_ink.float(i) + number.noise(own, 3, 6) * 0.8) *
            (std.math.tau / @as(f64, blade_count));
        const flickers: i32 = @intCast((patch.t + i * 3) / 7);
        const far = 1.12 + 0.16 * number.noise(own, flickers, 8);
        const x = number.half_even(patch.at[0] + trig.cos(turn) * patch.radius * far);
        const y = number.half_even(patch.at[1] + trig.sin(turn) * patch.radius * 0.5 * far);
        for (0..2 + (patch.t / 3 + i) % 3) |j| {
            const bent: f64 = if (j > 1) 1 else 0;
            pen.put(x + bent, y - cyborg_ink.float(j), if (j > 0) .sand else .orange);
        }
    }
}

/// a hole in what it burns on, seen from above as the patch is
pub const Gap = struct {
    at: [2]f64,
    wide: f64,

    fn holds(gap: Gap, foot: [2]f64) bool {
        return trig.hypot(foot[0] - gap.at[0], (foot[1] - gap.at[1]) / flat) < gap.wide;
    }
};

/// small fires that jump up in it, none out of a gap, and their sparks: they stand in the field,
/// behind who is there
pub fn flames(patch: *const Patch, pen: anytype, gaps: []const Gap) void {
    if (patch.lit) for (0..3 + number.count_of(patch.radius * 0.2)) |i| {
        const own: i32 = @intCast(i);
        const jump: i32 = @intCast((patch.t + i * 5) / 9);
        const k = cyborg_ink.float((patch.t + i * 5) % 9 + 1);
        const turn = number.noise(own, jump, 1) * std.math.tau;
        const far = @sqrt(number.noise(own, jump, 2)) * 0.8 * patch.radius;
        const tall = 5 + cyborg_ink.float(patch.level) + 3 * number.noise(own, jump, 3);
        const high = tall * trig.sin(k * (std.math.pi / 10.0));
        if (high <= 2) continue;
        const foot: [2]f64 = .{
            patch.at[0] + trig.cos(turn) * far,
            patch.at[1] + trig.sin(turn) * far * 0.42,
        };
        const stands = for (gaps) |gap| {
            if (gap.holds(foot)) break false;
        } else true;
        if (stands) tongue.draw(pen, foot, .{
            .high = high,
            .wide = 1.7 + 0.2 * cyborg_ink.float(patch.level),
            .seed = own * 7,
            .colors = &PoleFires.plain,
        }, @intCast(patch.t));
    };
    for (patch.embers) |slot| if (slot) |own| {
        var rolls: number.Rolls = .init(own.seed);
        flakes.draw(pen, .{
            .at = own.at,
            .up = 4,
            .drift = 0,
            .rise = 0.7,
            .phase = rolls.unit() * 6,
            .sway = 0.3,
            .life = ember_life,
            .colors = &ember,
        }, 0.98, own.age);
    };
}

test "patch: it lights, glides, grows, dies with the px compared with the picked strips" {
    const t = std.testing;
    var sum: u64 = 0;
    const pen: PxSum = .{ .sum = &sum };
    var patch: Patch = .init(.{ 100, 80 }, 3);
    for (0..60) |i| {
        if (i < 30) patch.steer(.{ 1, 0.5 }) else patch.steer(.{ -1, 0 });
        if (i == 20) patch.wants = radii[2];
        if (i == 48) patch.lit = false;
        patch.step(.{ 72, 64 }, .{ 143, 92 });
        try t.expect(patch.at[0] <= 143 and patch.at[1] <= 92);
        patch.draw(pen);
        patch.flames(pen, &.{});
    }
    try t.expectEqual(@as(u64, 9500355669095936068), sum);
    const before = sum;
    patch.draw(pen);
    try t.expectEqual(before, sum);
}

test "patch: over a hole as wide as it no flame stands, beside one all do" {
    const t = std.testing;
    var patch: Patch = .init(.{ 100, 80 }, 3);
    for (0..20) |_| patch.step(.{ 100, 80 }, .{ 100, 80 });
    patch.embers = @splat(null);
    var sums: [3]u64 = @splat(0);
    const gaps = [3][]const Gap{
        &.{}, &.{.{ .at = .{ 160, 80 }, .wide = 17 }}, &.{.{ .at = .{ 100, 80 }, .wide = 17 }},
    };
    for (&sums, gaps) |*sum, holes| patch.flames(PxSum{ .sum = sum }, holes);
    try t.expect(sums[0] != 0);
    try t.expectEqual(sums[0], sums[1]);
    try t.expectEqual(0, sums[2]);
}
