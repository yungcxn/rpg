//! the buster's light before it lands: at the muzzle, leaving it, on its way with fire behind it

const palette = @import("palette");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../ink.zig");
const globe = @import("globe.zig");
const flotsam = @import("flotsam.zig");

const Color = palette.Color;
const float = cyborg_ink.float;
const noise = cyborg_ink.noise;

pub const Held = struct {
    at: [2]f64,
    stage: usize,
    age: usize,
    t: usize,
    /// crumbs of earth fly in to it: not to one about to leave
    draws_in: bool = true,
};

/// at the muzzle while he loads, over the load's own light
pub fn held(to: anytype, h: Held) void {
    const ramp = globe.ramps[h.stage];
    const grown = 0.7 + 0.3 * @min(1, float(h.age) / 4);
    const r = globe.radius[h.stage] * grown;
    // crumbs of earth drawn in and pressed on
    if (h.draws_in) for (0..h.stage + 1) |k| {
        const age = cyborg_ink.wrap(float(h.t) * 0.09 + float(k) * 0.37, 1);
        const a = float(k) * 2.4 + age * 2.6;
        const d = r + 2 + (1 - age) * 13;
        const at = [2]f64{ h.at[0] + trig.cos(a) * d, h.at[1] + trig.sin(a) * d * 0.8 };
        if (at[1] >= to.floor) continue;
        flotsam.sliver(to.pen, at, a + 1.4, 2 + float(k % 2), &.{ ramp[0], ramp[1] });
    };
    globe.draw(to, h.at, .{
        .stage = h.stage,
        .t = h.t,
        .grown = h.age,
        .ahead = to.ahead,
        .turns = 0.22,
        .size = grown,
        .floor = to.floor,
    });
    // brown on his brown coat from the front and behind: there its heart glows through the crust
    if (h.stage != 1 or to.ahead[1] == 0) return;
    const beats: f64 = if (h.t % 8 < 4) 1.9 else 1.3;
    cyborg_ink.disc(to.pen, h.at[0], h.at[1], beats, .sand, 1);
    to.pen.put(h.at[0], h.at[1], .snow);
}

pub const Fly = struct {
    at: [2]f64,
    /// px flown
    far: f64,
    speed: f64,
    stage: usize,
    t: usize,
};

/// the first frames at the muzzle, `age` from the shot
pub fn birth(to: anytype, at: [2]f64, stage: usize, age: usize) void {
    if (age > 6) return;
    const ramp = globe.ramps[stage];
    const size = 3 + float(stage) * 1.7;
    // the crust it leaves in the muzzle: a torn collar that opens and falls
    for (0..stage + 3) |k| {
        const side: f64 = if (k % 2 == 0) -1 else 1;
        const a = side * (1.1 + 0.8 * noise(k, stage));
        const from = [2]f64{ at[0] - 1, at[1] };
        const go = flotsam.flung(from, a, size * 0.42, 0.2, age, to.under);
        const long = size * 0.6 * (1 - float(age) / 8);
        const hot: usize = if (age < 2) 1 else 0;
        const lanes = [_]Color{ ramp[2 + hot], ramp[1 + hot] };
        flotsam.sliver(to.way, go.at, a, long, &lanes);
    }
    if (age < 2) cyborg_ink.star(to.way, at[0], at[1], size * 1.2, size, &.{
        .snow, ramp[2], ramp[1],
    });
}

/// what the shot's kick leaves where he stood: his heels' ruts by `way`, dust thrown up behind him
pub fn skid(way: anytype, pen: anytype, at: [2]f64, age: usize, stage: usize) void {
    if (stage < 3 or age < 3 or age > 24) return;
    const earth = cyborg_ink.in_light(way, &.{});
    const dug: usize = 3 + stage * 2;
    for (0..dug) |k| {
        if (noise(k, stage) * 24 < float(age) - 8) continue;
        earth.put(at[0] + 6 + float(k), at[1], .rust);
        if (k % 3 != 0) earth.put(at[0] + 6 + float(k), at[1] + 1, .wine);
    }
    for (0..stage - 1) |k| {
        const out = float(k) * 3.4 - 3;
        const r = 1.6 + float(stage) * 0.3;
        cyborg_ink.puff(pen, at[0] - out, at[1] - 2, r, age - 3, 15, k + stage, at[1] + 1);
    }
}

/// strands of fire that wave, thin out and let go of flakes: a dark skin, then the light in it
fn wisps(way: anytype, at: [2]f64, r: f64, long: f64, f: Fly) void {
    const ramp = globe.ramps[f.stage];
    const count: usize = @min(5, f.stage + 1);
    // the big ball hides the roots of its strands
    const full = f.stage == 5;
    const spread: f64 = if (full) 0.3 else 0.5;
    const hottest: usize = if (full or f.stage == globe.shard_stage) 2 else 3;
    for (0..2) |pass| for (0..count) |k| {
        const lane = float(k) - float(count - 1) / 2;
        const reach = long * (0.62 + 0.38 * noise(k, f.stage + 4)) *
            (if ((f.t / 2 + k) % 2 == 0) @as(f64, 1) else 0.84);
        var d: f64 = 0;
        while (d < reach) : (d += 0.5) {
            const u = d / reach;
            const sway = trig.sin(d * 0.24 - float(f.t) * 0.9 + float(k) * 2.1) *
                (0.6 + u * r * 0.42);
            const y = at[1] + lane * r * spread * (1 - u * 0.4) + sway;
            const w = r * 0.42 * (1 - u) + 0.2;
            if (pass == 0) {
                const skin = if (u < 0.75) ramp[0] else ramp[1];
                cyborg_ink.disc(way, at[0] - d, y, w + 1, skin, 1);
            } else if (u < 0.78) {
                const cooler: usize = if (u < 0.5) 2 else 1;
                const tone = ramp[if (u < 0.22) hottest else cooler];
                cyborg_ink.disc(way, at[0] - d, y, w * 0.72, tone, 1);
            }
        }
        const flake = cyborg_ink.wrap(float(f.t) * 1.7 + float(k) * 5, 12);
        if (pass == 1) flotsam.sliver(way, .{
            at[0] - reach - flake,
            at[1] + lane * r * 0.6 + trig.sin(flake) * 1.4,
        }, 0.5 * trig.sin(flake + float(k)), 3 - flake * 0.16, &.{ ramp[1], ramp[0] });
    };
}

pub fn fly(to: anytype, f: Fly) void {
    const r = globe.radius[f.stage];
    const long = @min(f.far + r + 3, 5 + float(f.stage) * 7);
    // the shard's outline stays free of its flame
    const root: f64 = if (f.stage == globe.shard_stage) 6 else 0;
    wisps(to.way, .{ f.at[0] - root, f.at[1] }, r, @max(2, long - root), f);
    shed(to, f);
    if (f.stage > 0) return globe.draw(to, f.at, .{
        .stage = f.stage,
        .t = f.t,
        .speed = f.speed,
        .ahead = to.ahead,
        .floor = to.floor,
    });
    globe.draw(to, f.at, .{ .stage = 0, .t = f.t, .floor = to.floor });
    // the air pressed white before the small one; where bodies run they stand free on the grass
    const press = @min(1.2, f.speed / 7);
    var a: f64 = -press;
    while (a <= press) : (a += 0.12) {
        to.way.put(f.at[0] + trig.cos(a) * (r + 2), f.at[1] + trig.sin(a) * (r + 2), .snow);
    }
}

/// what a stage loses on its way, its own matter each: grit, ice, sparks, vapour, plates
fn shed(to: anytype, f: Fly) void {
    if (f.stage == 0) return;
    const ramp = globe.ramps[f.stage];
    const way = to.way;
    for (0..3 + f.stage) |k| {
        const back = globe.radius[f.stage] + 3 +
            cyborg_ink.wrap(float(f.t) * 2.6 + float(k) * 8.3, 32);
        if (back > f.far) continue;
        const u = back / 36;
        const side = flotsam.jitter(k, f.stage + 30);
        const wide = globe.radius[f.stage] + 2 + u * 5;
        const at = [2]f64{ f.at[0] - back, f.at[1] + side * wide };
        switch (f.stage) {
            1 => {
                const y = @min(to.under, at[1] + u * u * 12);
                way.put(at[0], y, if (u < 0.4) .sand else .orange);
                way.put(at[0] + 1, y, .rust);
                way.put(at[0], y + 1, .wine);
            },
            2 => flotsam.sliver(way, at, float(k) + u * 5, 4 - u * 2, &.{ .snow, .blue }),
            3 => cyborg_ink.line(
                way,
                at[0],
                at[1] + side * u * 6,
                at[0] + 4,
                at[1] - side * 2,
                &.{if (u < 0.5) .sand else .red},
            ),
            4 => flotsam.puff(way, at, 2.6 - u, 0.3 + u * 0.7, flotsam.steam, to.under),
            else => if (k % 2 == 0) {
                const y = @min(to.under, at[1] + u * u * 16);
                flotsam.sliver(way, .{ at[0], y + 1 }, float(k) + u * 6, 4, &.{.ink});
                flotsam.sliver(way, .{ at[0], y }, float(k) + u * 6, 4, &.{ ramp[0], .navy });
            } else {
                const end = [2]f64{ at[0] + 9, at[1] - side * 4 };
                flotsam.bolt(way, at, end, f.t / 2 + k, 3, &.{ .pink, .purple });
            },
        }
    }
}
