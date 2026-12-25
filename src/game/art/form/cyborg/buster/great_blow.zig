//! the blow on the hung sphere, one a level: straight, back fist, hook out of the ground

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../ink.zig");
const flotsam = @import("flotsam.zig");

const Color = palette.Color;
const float = cyborg_ink.float;
const noise = cyborg_ink.noise;

pub const Kind = enum { straight, back_fist, hook };

/// the light round his fist stands before the drawn one
fn reach(kind: Kind) [2]f64 {
    return switch (kind) {
        .straight => .{ 7, 2 },
        .back_fist => .{ 7, 3 },
        .hook => .{ 8, 0 },
    };
}

/// from the fist's mark to the sphere's middle while the knuckles sink into it
pub fn hangs_off(kind: Kind) [2]f64 {
    return switch (kind) {
        .straight => .{ 17, -4 },
        .back_fist => .{ 17, -2 },
        .hook => .{ 16, -5 },
    };
}

/// how the sphere gives way: under 1 flat against a level blow, over 1 against one from below
pub fn dents(kind: Kind) f64 {
    return switch (kind) {
        .straight => 0.74,
        .back_fist => 0.8,
        .hook => 1.14,
    };
}

fn aim_of(kind: Kind) f64 {
    return switch (kind) {
        .straight => 0,
        .back_fist => 8,
        .hook => -32,
    };
}

const side_fist = [_][]const u8{
    "...kkkkkkk..",
    ".kkieeeeWWk.",
    "kpiieekWWWWk",
    "kpiieeekkkk.",
    "kpiieekWWWWk",
    "kpiiikkkkkk.",
    "kpikeeeekWWk",
    "kppkeeeekkk.",
    ".kkpkkkkWWk.",
    "...kkkkkkk..",
};
const rising_fist = [_][]const u8{
    "....kk.kk...",
    "..kkWWkWWkk.",
    ".kWkWWkWWkWk",
    ".kWkeekeekWk",
    "kkekeeeeekek",
    "kiekkkkkeeek",
    "kikeeeeekeik",
    "kpkeeeekiipk",
    ".kpkkkkiipk.",
    "..kppiippk..",
    "...kkkkkk...",
};

/// how long the light stands before the drawn fist, and how far out in the end
pub const fist_lit = 6;
const drawn_in = [fist_lit]f64{ 1, 1, 1, 1, 0.75, 0.4 };

/// the ionized fist whole, for the frames of the blow
pub fn fist(pen: anytype, kind: Kind, mark: [2]f64, age: usize) void {
    const full = reach(kind);
    const off = [2]f64{ full[0] * drawn_in[age], full[1] };
    const rows: []const []const u8 = if (kind == .hook) &rising_fist else &side_fist;
    // the arm drives out to it on its own light
    const wrist = [2]f64{ mark[0] + off[0] - 3, mark[1] + off[1] + 1 };
    const elbow = if (kind == .hook)
        [2]f64{ mark[0] - 4, mark[1] + 8 }
    else
        [2]f64{ mark[0] - 2, mark[1] + 3 };
    cyborg_ink.bar(pen, elbow, wrist, 7, 7, &.{.ink});
    cyborg_ink.bar(pen, elbow, wrist, 5, 5, &.{ .peach, .pink, .purple });
    flotsam.stamp(pen, rows, .{ mark[0] + off[0], mark[1] + off[1] });
}

/// where the fist has been: `u` 0 where it was drawn back, 1 on the sphere; `on` is its mark now
fn way(kind: Kind, body: f64, on: [2]f64, u: f64, floor: f64) [2]f64 {
    switch (kind) {
        .straight => return cyborg_ink.mix(.{ body - 21, on[1] + 2 }, .{ on[0] + 1, on[1] }, u),
        .back_fist => {
            const a = std.math.degreesToRadians(215 - 205 * u);
            const wide = on[0] + 2 - body;
            return .{ body + trig.cos(a) * (wide + 7 * (1 - u)), on[1] + trig.sin(a) * 7 };
        },
        .hook => {
            const from = [2]f64{ body - 17, floor - 6 };
            const via = [2]f64{ body + 5, floor + 7 };
            return cyborg_ink.bend(from, via, .{ on[0] + 3, on[1] + 2 }, u);
        },
    }
}

const lives = 5;
const smear_step = 0.012;
const smear_steps = 84;
// how the band widens along its way
const widens = blk: {
    @setEvalBranchQuota(20_000);
    var out: [smear_steps + 1]f64 = undefined;
    for (&out, 0..) |*wide, i| {
        wide.* = std.math.pow(f64, @as(f64, @floatFromInt(i)) / smear_steps, 0.6);
    }
    break :blk out;
};

fn root_of(u: f64) f64 {
    const at = @min(u, 1) * smear_steps;
    const i: usize = @intFromFloat(at);
    const next = widens[@min(i + 1, smear_steps)];
    return widens[i] + (next - widens[i]) * (at - @floor(at));
}

/// one torn band of light behind the fist: thin where it began, eaten from there
pub fn smear(
    pen: anytype,
    kind: Kind,
    body: f64,
    on: [2]f64,
    age: usize,
    accent: [4]Color,
    floor: f64,
) void {
    if (age >= lives) return;
    const eaten = float(age * age) / float(lives * lives);
    const fat: f64 = if (kind == .straight) 7.5 else 8.5;
    const tones = [4]Color{ accent[0], accent[1], accent[2], .snow };
    for (tones, 0..) |tone, pass| {
        const part = ([4]f64{ 1, 0.76, 0.5, 0.26 })[pass];
        const starts = @max(eaten, ([4]f64{ 0, 0.1, 0.3, 0.5 })[pass]);
        var u = starts;
        while (u <= 1) : (u += smear_step) {
            const seed: usize = @intFromFloat(u * 16);
            if (age > 1 and noise(seed, age + 40) < float(age) * 0.16) continue;
            const at = way(kind, body, on, u, floor);
            const wide = fat * root_of(u) * part * (1 - 0.12 * float(age));
            if (at[1] > floor + 1) continue;
            cyborg_ink.disc(pen, at[0], at[1], wide / 2, tone, 1);
        }
    }
}

/// where knuckles and sphere meet: a flash across the blow, its force thrown out on the far side
pub fn lands(
    pen: anytype,
    kind: Kind,
    sphere: [2]f64,
    age: usize,
    accent: [4]Color,
    floor: f64,
) void {
    if (age > 6) return;
    const aim = aim_of(kind);
    const touch = cyborg_ink.polar(sphere, aim + 180, 6);
    if (age < 3) for ([2]f64{ 90, -90 }) |side| {
        const long = ([3]f64{ 9, 14, 7 })[age];
        const tip = cyborg_ink.polar(touch, aim + side - 14 * side / 90, long);
        cyborg_ink.bar(pen, touch, tip, 4.6, 0.8, &.{accent[1]});
        cyborg_ink.bar(pen, touch, cyborg_ink.mix(touch, tip, 0.8), 2.4, 0.6, &.{.snow});
    };
    const back = [_]Color{ .snow, accent[2], accent[1], accent[0] };
    cyborg_ink.sparks(pen, touch, age, 17, .{
        .n = 8,
        .aim = aim + 180,
        .fan = 80,
        .speed = 3.4,
        .life = 7,
        .colors = &back,
        .ground = floor,
    });
    if (age < 5) for (0..5) |k| {
        const lean = aim + (float(k) - 2) * 17;
        const out = 10 + float(age) * 4;
        const long = (if (k % 2 == 0) @as(f64, 9) else 5) * (1 - float(age) / 6);
        const from = cyborg_ink.polar(sphere, lean, out);
        const to = cyborg_ink.polar(from, lean, long);
        if (@max(from[1], to[1]) > floor) continue;
        cyborg_ink.bar(pen, from, to, 2.6, 0.8, &.{ accent[2], accent[1] });
    };
    if (kind == .hook) flotsam.clods(
        pen,
        .{ sphere[0] - 16, floor - 1 },
        age,
        .{ .count = 6, .speed = 3, .seed = 23, .floor = floor },
    );
}
