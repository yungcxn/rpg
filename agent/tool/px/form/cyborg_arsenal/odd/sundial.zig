//! he is the needle of a sundial: his shadow is the blade, and at noon every shadow stands up

const std = @import("std");
const palette = @import("palette");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const ease = @import("engine:ease.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const lab = @import("lab.zig");

const float = form_fx.float;
const since = cyborg_ideas.since;
const Cast = cyborg_ideas.Cast;
const Key = cyborg_ideas.Key;
const Color = palette.Color;

const at = [2]f64{ 88, 44 };
const rx = 66;
const ry = 16;
const keys = cyborg_ideas.stand("idle", 1) ++ [_]Key{
    .{ .move = "od_dial", .frame = 0, .hold = 12 },
    .{ .move = "od_dial", .frame = 1, .hold = 9 },
    .{ .move = "od_dial", .frame = 2, .hold = 13 },
    .{ .move = "od_dial", .frame = 0, .hold = 7 },
    .{ .move = "od_dial", .frame = 1, .hold = 13 },
    .{ .move = "od_dial", .frame = 3, .hold = 17 },
    .{ .move = "od_dial", .frame = 4, .hold = 8 },
    .{ .move = "od_dial", .frame = 0, .hold = 19 },
} ++ cyborg_ideas.stand("idle", 2);
const opens = cyborg_ideas.start_of(&keys, 1);
const ticks = [_]usize{
    cyborg_ideas.start_of(&keys, 2), cyborg_ideas.start_of(&keys, 3),
    cyborg_ideas.start_of(&keys, 4), cyborg_ideas.start_of(&keys, 5),
};
const hours = [_]f64{ -150, -90, 12, 60, 152 };
const noon = cyborg_ideas.start_of(&keys, 6);
const burst = cyborg_ideas.start_of(&keys, 7);

const Mob = struct { x: f64, y: f64, hit: ?usize, push: f64 };
const mobs = [_]Mob{
    .{ .x = 46, .y = 35, .hit = null, .push = 0 },
    .{ .x = 138, .y = 49, .hit = ticks[1] + 1, .push = 7 },
    .{ .x = 40, .y = 56, .hit = ticks[3] + 1, .push = -6 },
};

pub fn draw(cast: Cast, out: []Canvas) !void {
    const poses = cyborg_ideas.plan(at[0], &keys);
    for (out, 0..) |c, t| {
        dial(c, t);
        if (t >= opens and t < burst) hand(c, t);
        for (mobs, 0..) |mob, k| {
            if (k == 1) self(c, cast, poses[t], t);
            const hit = if (mob.hit) |hit_at| since(t, hit_at) else null;
            const moved = if (hit) |age|
                mob.push * ease.out(.cubic, @min(1, float(age + 1) / 8))
            else
                0;
            const x = mob.x + moved;
            const up = since(t, burst + k * 2);
            const lift = if (up) |age| lifted(age) else 0;
            if (t >= noon and up == null) pool(c, x, mob.y, lab.part(t, noon, burst - 3));
            if (up) |age| needles(c, x, mob.y, age, k);
            const white = hit != null and hit.? < 2 or up != null and up.? < 2;
            const hurt = hit != null and hit.? < 9 or up != null and up.? < 26;
            try lab.crab(c, cast, t + k * 5, x, .{
                .y = mob.y - lift,
                .hurt = if (hurt) (t / 3) % 3 else null,
                .solid = if (white) .snow else null,
                .flip = x > at[0],
                .shaded = t < noon or t > burst + 30,
            });
            if (up) |age| front(c, x, mob.y, age, k);
            if (hit) |age| if (age < 18) wound(c, x, mob.y - 8, age, mob.push);
        }
    }
}

fn lifted(age: usize) f64 {
    const old = float(age);
    if (age < 14) return 15 * ease.out(.quart, @min(1, (old + 1) / 4)) - old * 0.15;
    return @max(0, 13 - (old - 14) * (old - 14) * 0.3);
}

fn self(c: Canvas, cast: Cast, pose: cyborg_ideas.Pose, t: usize) void {
    form_fx.shade(c, pose.x, at[1] + 1, 7);
    if (t >= opens and t < noon or t >= burst and t < burst + 20) {
        // the blade held up is the tip of the needle
        const top = at[1] - 23;
        const long = 11 * @min(1, float(t - opens + 1) / 5);
        const lean: f64 = pick: {
            if (pose.frame == 1) break :pick -3;
            if (pose.frame == 2) break :pick 3;
            break :pick 0;
        };
        c.line(pose.x + lean, top + 5, pose.x + lean, top - long, &.{ .ink, .ink, .ink });
        c.line(pose.x + lean, top + 5, pose.x + lean, top - long, &.{ .sand, .snow });
        c.put(pose.x + lean, top - long - 1, .snow);
        for (ticks) |tick| if (since(t, tick)) |age| if (age < 4) {
            const w = float(8 - age * 2);
            // a spray up off the tip: a level glint would make a cross of the blade
            for ([_]f64{ -150, -120, -60, -30 }) |deg| form_fx.ray(
                c,
                pose.x + lean,
                top - long - 1,
                std.math.degreesToRadians(deg),
                w * 0.7,
                &.{ .snow, .sand },
            );
        };
    }
    form_fx.body(c, cast.rig(pose.move), pose.frame, pose.x, at[1], null);
}

fn on_dial(deg: f64, far: f64) [2]f64 {
    const a = std.math.degreesToRadians(deg);
    return .{ at[0] + @cos(a) * rx * far, at[1] + 2 + @sin(a) * ry * far };
}

// twelve marks pressed in the grass, cut one after the other, the one that is struck glows
fn dial(c: Canvas, t: usize) void {
    if (t < opens) return;
    for (0..12) |k| {
        if (t < opens + 2 + k / 2 or t > burst + 12 + k) continue;
        const deg = -150 + float(k) * 30;
        const big = k % 3 == 2;
        const outer = on_dial(deg, 1.03);
        const inner = on_dial(deg, if (big) 0.86 else 0.94);
        const near = @abs(std.math.wrap(facing(t) - deg, 180)) < 14 and t < noon;
        c.line(inner[0], inner[1] + 1, outer[0], outer[1] + 1, &.{.navy});
        const plain: Color = if (big) .sand else .lime;
        c.line(inner[0], inner[1], outer[0], outer[1], &.{if (near) .snow else plain});
    }
}

fn facing(t: usize) f64 {
    if (since(t, noon)) |age| return hours[4] + 2.5 * float(age * age);
    var deg = hours[0];
    for (ticks, 0..) |tick, k| {
        // a clock's step: gone at once, a little too far, back
        const step = [_]f64{ 0.35, 1.0, 1.08, 1.03 };
        if (since(t, tick)) |age| deg = lab.mix(
            hours[k],
            hours[k + 1],
            if (age < 4) step[age] else 1,
        );
    }
    return deg;
}

// the shadow as a clock hand, the land it crossed still dark behind it in torn strips
fn hand(c: Canvas, t: usize) void {
    const grown = ease.out(.cubic, lab.part(t, opens, opens + 9));
    const long = grown * (1 - ease.out(.cubic, lab.part(t, burst - 8, burst)) * 0.9);
    const now = facing(t);
    const before = facing(t -| 3);
    const span = std.math.clamp(now - before, 0, 330);
    if (t > opens + 3 and span > 1) {
        var d: f64 = 0;
        while (d < span) : (d += 0.6) {
            var r: f64 = 0.16;
            while (r < long) : (r += 0.012) {
                const lane: usize = @intFromFloat(r * 14);
                if (form_fx.noise(lane, 5) * span < d * 0.95) continue;
                const p = on_dial(now - d, r);
                const edge = r > long * 0.93;
                lab.turf(
                    c,
                    p[0],
                    p[1],
                    pick: {
                        if (edge) break :pick .snow;
                        if (d < span * 0.3) break :pick .purple;
                        break :pick .navy;
                    },
                );
            }
        }
    }
    var r: f64 = 0.04;
    while (r < long) : (r += 0.008) {
        const u = r / long;
        const shape: f64 = pick: {
            if (u < 0.12) break :pick 3.6;
            if (u < 0.7) break :pick 2.2 + u * 1.6;
            break :pick 11.2 * (1 - u);
        };
        const p = on_dial(now, r);
        const a = std.math.degreesToRadians(now);
        const side = [2]f64{ -@sin(a) * 0.9, @cos(a) * 0.62 };
        var w = -shape;
        while (w <= shape) : (w += 0.4) {
            const rim = @abs(w) > shape - 0.9;
            const color: Color = if (rim and w > 0) .purple else .ink;
            c.put(p[0] + side[0] * w, p[1] + side[1] * w, color);
        }
    }
    if (t >= noon) pool(c, at[0], at[1], lab.part(t, noon, burst - 3));
}

// noon: the shadow drawn in under the feet, black and brimming
fn pool(c: Canvas, x: f64, y: f64, u: f64) void {
    const wide = 7 + 5 * u;
    form_fx.oval(c, x, y + 1, wide + 1, 3.4 + u, .purple, 1);
    form_fx.oval(c, x, y + 1, wide, 2.6 + u, .ink, 1);
}

const cluster = [_][3]f64{
    .{ -7, 21, 3 },
    .{ 6, 25, 3 },
    .{ 0, 37, 4 },
    .{ -11, 11, 2 },
    .{ 11, 13, 2 },
};

fn needles(c: Canvas, x: f64, y: f64, age: usize, k: usize) void {
    if (age < 34) pool(c, x, y, @max(0, 1 - float(age -| 20) / 14));
    for (cluster[0..3], 0..) |s, i| needle(c, x + s[0], y, s, age, i + k);
    if (age < 4) for (0..7) |j| {
        const a = -2.9 + float(j) * 0.44;
        const from = 9 + float(age) * 5;
        const tail = [2]f64{ x + @cos(a) * from, y - 9 + @sin(a) * from };
        c.line(tail[0], tail[1], tail[0] + @cos(a) * 6, tail[1] + @sin(a) * 6, &.{.snow});
    };
}

fn front(c: Canvas, x: f64, y: f64, age: usize, k: usize) void {
    for (cluster[3..], 0..) |s, i| needle(c, x + s[0], y + 3, s, age, i + k + 3);
    lab.chips(c, age, x, y, .{
        .count = 11,
        .speed = 3.2,
        .floor = y + 5,
        .colors = &.{ .snow, .purple, .navy, .ink },
        .seed = k + 3,
    });
}

// a black needle with one lit edge; it goes as it came, straight down
fn needle(c: Canvas, x: f64, y: f64, s: [3]f64, age: usize, seed: usize) void {
    const sinks = 13 + seed % 4;
    const rise = ([_]f64{ 0.7, 1.12, 1.05, 1 })[@min(3, age)];
    const down = float(age -| sinks) / 9;
    const tall = s[1] * rise * (1 - down * down);
    if (tall < 1) return;
    var h: f64 = 0;
    while (h < tall) : (h += 1) {
        const half = s[2] * (1 - h / tall);
        var w = -@ceil(half);
        while (w <= @ceil(half)) : (w += 1) {
            const lean = s[0] * 0.025 * h;
            const lit: Color = if (age < 3) .snow else .pink;
            const color: Color = pick: {
                if (w <= -half) break :pick lit;
                if (w >= half) break :pick .purple;
                break :pick .ink;
            };
            c.put(x + lean + w, y - h, color);
        }
    }
}

fn wound(c: Canvas, x: f64, y: f64, age: usize, push: f64) void {
    if (age < 4) {
        const long = 16 - float(age) * 2;
        c.line(
            x - long,
            y + 3,
            x + long,
            y - 3,
            if (age < 2) &.{ .purple, .snow, .snow } else &.{.purple},
        );
    }
    lab.chips(c, age, x, y, .{
        .count = 8,
        .way = if (push > 0) -30 else -150,
        .fan = 100,
        .life = 18,
        .floor = y + 11,
        .colors = &.{ .snow, .purple, .navy, .ink },
    });
}
