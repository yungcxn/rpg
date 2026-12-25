//! the buster's light as it lands: the shot goes off on the shell, then its bodies one by one

const std = @import("std");
const palette = @import("palette");
const ease = @import("engine:ease.zig");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../ink.zig");
const globe = @import("globe.zig");
const flotsam = @import("flotsam.zig");
const orbits = @import("orbits.zig");

const Color = palette.Color;
const float = cyborg_ink.float;
const noise = cyborg_ink.noise;

/// blows of the bodies after the shot's own
const moons = [globe.stages]usize{ 0, 0, 1, 1, 2, 3 };
/// it stands pressed on the shell so many frames before it goes off
pub const pressed = 2;
const gap = 4;

/// the frame after the touch blow k falls
pub fn beat_at(k: usize) usize {
    return if (k == 0) 0 else pressed - 1 + k * gap;
}

pub const Hit = struct {
    /// where the shot stood as its front touched the foe
    at: [2]f64,
    /// where it goes off in the foe, and the foe's middle now
    core: [2]f64,
    foe: [2]f64,
    stage: usize,
    age: usize,
    t: usize,
    /// it ends on this foe
    last: bool,
};

/// the scorched dish it leaves in the grass
pub fn behind(on: anytype, x: f64, floor: f64, stage: usize, age: usize) void {
    if (stage < 3 or age > 34) return;
    const ramp = globe.ramps[stage];
    const half = 5 + float(stage) * 2.4;
    const pen = cyborg_ink.in_light(on, if (age < 7) &.{ramp[2]} else &.{});
    var d = -half;
    while (d <= half) : (d += 1) {
        const w = 1 - @abs(d) / half;
        const seed: usize = @intFromFloat(d + half);
        if (noise(seed, 7) + w * 0.7 < float(age) / 26) continue;
        pen.put(x + d, floor, if (age < 7 and w > 0.4) ramp[2] else .wine);
        if (w > 0.35) pen.put(x + d, floor + 1, .wine);
    }
}

pub fn hit(to: anytype, h: Hit) void {
    const ramp = globe.ramps[h.stage];
    const size = float(h.stage);
    const stands: usize = if (h.stage == 0) 0 else pressed;
    const r = globe.radius[h.stage];
    const touch = [2]f64{ h.at[0] + to.ahead[0] * r, h.at[1] + to.ahead[1] * r };
    const colors = [_]Color{ .snow, ramp[2], ramp[1], ramp[0] };
    const in = [2]f64{ h.at[0] + to.ahead[0], h.at[1] + to.ahead[1] };
    const how: globe.Drawn = .{
        .stage = h.stage,
        .t = h.t,
        .ahead = to.ahead,
        .floor = to.floor,
    };
    if (h.age < stands) {
        // stopped by the shell, squeezed against it, the grit flies back off the touch
        globe.draw(to, in, how);
        cyborg_ink.star(to.way, h.at[0] + r + 1, h.at[1], 3, 5 + size, &.{ .snow, ramp[2] });
    }
    cyborg_ink.sparks(to.pen, touch, h.age, h.stage + 2, .{
        .n = 3 + h.stage * 2,
        .aim = to.back,
        .fan = 40,
        .speed = 2.6 + size * 0.5,
        .colors = &colors,
        .ground = to.floor,
    });
    if (!h.last or h.age < stands) return;
    const age = h.age - stands;
    // the core goes off: unequal tongues, then the crust in plates
    if (age < 7) cyborg_ink.burst(to.pen, h.core, age, h.stage * 3, 5 + size * 3.6, &colors);
    if (h.stage >= 3 and age >= 2) smoke(to.pen, h.core, age, h.stage);
    crust(to, h.core, age, h.stage);
    if (h.stage == 1) grit(to.pen, h.core, h.foe, age);
    swing_in(to.pen, h, globe.swarm(in, how), &colors, to.floor);
}

/// at a wall or its way's end: it goes off for itself, its crust falls
pub fn spent(to: anytype, at: [2]f64, age: usize, stage: usize) void {
    const ramp = globe.ramps[stage];
    const colors = [_]Color{ .snow, ramp[2], ramp[1], ramp[0] };
    const size = 5 + float(stage) * 2.2;
    if (age < 7) cyborg_ink.burst(to.pen, at, age, stage * 3, size, &colors);
    if (stage >= 3 and age >= 2) smoke(to.pen, at, age, stage);
    crust(to, at, age, stage);
}

/// on a wall: squeezed flat it goes off before it, its bodies are thrown back and roll out cold
pub fn walled(to: anytype, on: [2]f64, h: struct { age: usize, stage: usize, t: usize }) void {
    const ramp = globe.ramps[h.stage];
    const size = float(h.stage);
    const r = globe.radius[h.stage];
    const at = [2]f64{ on[0] - to.ahead[0] * r, on[1] - to.ahead[1] * r };
    const colors = [_]Color{ .snow, ramp[2], ramp[1], ramp[0] };
    if (h.age < pressed) {
        globe.draw(to, at, .{ .stage = h.stage, .t = h.t, .ahead = to.ahead, .floor = to.floor });
        cyborg_ink.star(to.way, at[0] + r, at[1], 4, 7 + size * 1.6, &.{ .snow, ramp[2] });
        return;
    }
    const age = h.age - pressed;
    if (age < 7) cyborg_ink.burst(to.pen, at, age, h.stage * 3 + 1, 5 + size * 3, &colors);
    cyborg_ink.sparks(to.pen, at, age, h.stage + 7, .{
        .n = 4 + h.stage * 2,
        .aim = to.back,
        .fan = 70,
        .speed = 3 + size * 0.3,
        .colors = &colors,
        .ground = to.floor,
    });
    crust(to, at, age, h.stage);
    if (h.stage >= 3 and age >= 2) smoke(to.pen, at, age, h.stage);
    if (age > 22) return;
    const back = std.math.degreesToRadians(to.back);
    for (0..h.stage) |k| {
        const angle = back + flotsam.jitter(k, h.stage) * 1.5;
        const speed = 1.4 + size * 0.2 + 2.2 * noise(k, 5);
        // toward us it falls farther down the screen
        const floor = to.floor + @max(0, -to.ahead[1]) * (6 + float(k % 3) * 5);
        const go = flotsam.flung(at, angle, speed, 0.28, age, floor);
        if (go.lies and age > 14 + k) continue;
        const tail = flotsam.trailed(at, angle, speed, 0.28, age, floor).at;
        if (!go.lies) cyborg_ink.bar(to.pen, go.at, tail, 2.4, 0.8, &.{ ramp[2], ramp[1] });
        globe.bead(to.pen, .{ go.at[0], go.at[1] - 1 }, h.stage);
    }
}

/// its bodies did not stop with it: they leave their orbits, swing in round the foe and land, two
/// at a time off the last stages
fn swing_in(
    pen: anytype,
    h: Hit,
    bodies: orbits.Swarm,
    colors: []const Color,
    floor: f64,
) void {
    const ramp = globe.ramps[h.stage];
    const size = float(h.stage);
    for (0..moons[h.stage]) |beat| {
        const over = cyborg_ink.since(h.age, beat_at(beat + 1)) orelse continue;
        if (over >= 6) continue;
        const long = 8 + size * 0.8 + float(beat) * 2;
        const at = moon_in(h.foe, float(beat), 0, size, floor);
        cyborg_ink.burst(pen, at, over, beat + 40, long, colors);
    }
    if (moons[h.stage] == 0) return;
    // body after body to the next blow, round again past the last
    var beat: usize = 0;
    var round: f64 = 0;
    for (0..h.stage) |k| {
        defer {
            beat += 1;
            if (beat == moons[h.stage]) {
                beat = 0;
                round += 1;
            }
        }
        const lands = beat_at(beat + 1);
        if (h.age >= lands) continue;
        const mate = round * @as(f64, if (h.stage < 4) 0.9 else 1.36);
        for (0..5) |j| {
            const late = float(4 - j) * 0.6;
            const u = 1 - (float(lands - h.age) + late) / float(lands - pressed + 1);
            const off = orbits.place(bodies, k, 0).at;
            const to = moon_in(h.foe, float(beat) + mate, 1 - u, size, floor);
            const spot = cyborg_ink.mix(off, to, @floatCast(ease.smoothstep(@floatCast(u * 1.7))));
            if (j == 4) globe.bead(pen, spot, h.stage) else {
                const tone = ramp[2 - (3 - j) / 2];
                cyborg_ink.disc(pen, spot[0], spot[1], 1.8 - late * 0.5, tone, 1);
            }
        }
    }
}

/// the first stage lands no body: its crust breaks in glowing crumbs that rain on the foe
fn grit(pen: anytype, at: [2]f64, foe: [2]f64, age: usize) void {
    const lands = beat_at(1) + 4;
    for (0..4) |k| {
        const to = [2]f64{ foe[0] - 5 + float(k) * 4, foe[1] - 1 };
        const u = float(age) / float(lands - pressed + k);
        if (u >= 1) continue;
        const via = [2]f64{ (at[0] + to[0]) / 2 - 3, at[1] - 24 - float(k % 2) * 7 };
        const on = cyborg_ink.bend(at, via, to, u);
        const was = cyborg_ink.bend(at, via, to, @max(0, u - 0.14));
        cyborg_ink.bar(pen, on, was, 2.4, 0.8, &.{ .sand, .rust });
        pen.put(on[0], on[1], .snow);
    }
}

/// thin dark curls that climb out of the hole it left
fn smoke(on: anytype, at: [2]f64, age: usize, stage: usize) void {
    const pen = cyborg_ink.in_light(on, &.{});
    const life = 12 + float(stage) * 2;
    for (0..stage - 1) |k| {
        const now = float(cyborg_ink.since(age, k * 2) orelse continue);
        if (now >= life) continue;
        const side = flotsam.jitter(k, stage) * (4 + float(stage));
        for (0..7) |j| {
            const u = (now - float(j) * 0.8) / life;
            if (u < 0) break;
            const y = at[1] + 2 - u * (14 + float(stage) * 2);
            const x = at[0] + side + trig.sin(u * 7 + float(k) * 2) * (1 + u * 4) + u * 4;
            const w = (1.7 - float(j) * 0.18) * (1 - u * 0.6);
            cyborg_ink.disc(pen, x, y, w, if (j < 2 and u < 0.5) .purple else .navy, 1);
        }
    }
}

fn crust(to: anytype, at: [2]f64, age: usize, stage: usize) void {
    const pen = to.pen;
    const ramp = globe.ramps[stage];
    const skin = globe.skins[stage];
    const size = float(stage);
    if (stage == 0 or age < 1 or age > 40) return;
    const steel = cyborg_ink.in_light(pen, &.{});
    for (0..stage * 2 - 1) |k| {
        const a = -2.5 + 2.2 * noise(k, stage + 11);
        const speed = (1.4 + size * 0.42) * (0.6 + noise(3, k));
        // seen from the front and behind its plates lie about, not on one line
        const floor = to.floor + @abs(to.ahead[1]) * (float(k * 3 % 5) * 4 - 6);
        const go = flotsam.flung(at, a, speed, 0.24, age, floor);
        if (go.lies and age > 20 + k * 2) continue;
        const long = if (k % 2 == 0) 2 + size * 0.5 else 2;
        const turn = if (go.lies) 0.1 else float(age) * 0.5 + float(k);
        const cold = age > 7 + k;
        const lanes: []const Color = if (cold) &.{ skin[1], skin[0] } else &.{ ramp[2], ramp[1] };
        const y = if (go.lies) floor - 1 else go.at[1];
        flotsam.sliver(pen, .{ go.at[0], y + 1 }, turn, long, &.{.ink});
        flotsam.sliver(if (cold) steel else pen, .{ go.at[0], y }, turn, long, lanes);
    }
}

fn moon_in(mid: [2]f64, k: f64, left: f64, size: f64, floor: f64) [2]f64 {
    const a = -1.9 + k * 2.3 + left * 4.6;
    const d = 4 + left * (13 + size * 1.6);
    return .{ mid[0] + trig.cos(a) * d, @min(floor - 2, mid[1] + trig.sin(a) * d * 0.8) };
}

test "landing: a body lands on the tick its blow falls (system/weapon/Buster/Worlds.zig)" {
    try std.testing.expectEqual([4]usize{ 0, 5, 9, 13 }, .{
        beat_at(0), beat_at(1), beat_at(2), beat_at(3),
    });
}
