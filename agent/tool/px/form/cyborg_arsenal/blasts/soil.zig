//! the cannon's heavies that lean on the ground: the blast behind him, the mole, the fence

const std = @import("std");
const palette = @import("palette");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const charge = @import("../../cannon/charge.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const ease = @import("engine:ease.zig");
const pieces = @import("pieces.zig");

const Color = palette.Color;
const Cast = cyborg_ideas.Cast;
const Key = cyborg_ideas.Key;
const float = form_fx.float;
const noise = form_fx.noise;
const since = cyborg_ideas.since;
const start_of = cyborg_ideas.start_of;
const ground = form_fx.ground;

const fire = [_]Color{ .snow, .sand, .orange, .red, .wine };
const soot = [3]Color{ .rust, .wine, .ink };

const blast_keys = [_]Key{
    .{ .move = "idle", .hold = 10 },
    .{ .move = "cn_knee", .frame = 0, .hold = 20 },
    .{ .move = "cn_knee", .frame = 1, .hold = 7, .go = 32 },
    .{ .move = "cn_knee", .frame = 2, .hold = 5, .go = 16 },
    .{ .move = "cn_knee", .frame = 3, .hold = 20, .go = 22, .out = .cubic },
    .{ .move = "cn_knee", .frame = 4, .hold = 14 },
    .{ .move = "cn_knee", .frame = 5, .hold = 6 },
} ++ cyborg_ideas.stand("idle", 5);

/// a crab creeps up behind him: the cannon turned back over the hip, the blast throws him ahead,
/// he slides out on one knee and does not look round
pub fn backblast(cast: Cast, out: []Canvas) !void {
    const poses = cyborg_ideas.plan(86, &blast_keys);
    const go = start_of(&blast_keys, 2);
    const land = start_of(&blast_keys, 4);
    const hand = cast.mark("fist", poses[go - 1]);
    const mouth = [2]f64{ hand[0] - 4, hand[1] };
    for (out, 0..) |c, t| {
        const pose = poses[t];
        const fired = since(t, go);
        if (fired) |age| burnt(c, mouth[0] - 4, age);
        const creep = 22 + 22 * @min(1, float(t) / 26);
        const thrown = if (fired) |age| ease.out(.cubic, @min(1, float(age + 1) / 14)) else 0;
        const hop = if (fired) |age| 16 * @max(0, thrown * (1 - float(age) / 15)) else 0;
        try pieces.mob(c, cast, t, .{
            .x = creep - 14 * thrown,
            .lift = hop,
            .flip = false,
            .walks = t < 26,
            .hurt = if (fired) |age| (if (age < 40) age / 3 else null) else null,
            .flash = if (fired) |age| age < 3 else false,
        });
        if (fired) |age| if (age < 12) for (1..4) |back| {
            const from = poses[@max(go, t -| back * 2)];
            if (from.x >= pose.x - 3) continue;
            const rig = cast.rig(from.move);
            const keep = 0.75 - 0.15 * float(back);
            form_fx.ghost(c, rig, from.frame, from.x, ground, fire[back], keep);
        };
        cyborg_ideas.body(c, cast, pose, if (fired) |age| if (age < 2) .{
            .ramp = &.{ .red, .orange, .sand, .snow },
            .shift = 1,
            .x = pose.x - 8,
            .y = ground - 8,
            .radius = 9,
        } else null else null);
        if (t >= 11 and fired == null) {
            const age = t - 11;
            charge.wind(c, t, mouth[0], mouth[1], 3 + age / 4, 22, fire[0..3], 2);
            pieces.spikes(c, mouth, 2 + float(age) * 0.22, t / 2, fire[0..4]);
        }
        if (fired) |age| if (age < 34) blast(c, mouth, age);
        if (since(t, land)) |age| slide(c, pose.x, age);
    }
}

fn burnt(c: Canvas, x: f64, age: usize) void {
    if (age > 74) return;
    var d: f64 = 0;
    while (d < @min(58, 10 + float(age) * 14)) : (d += 1) {
        const seed: usize = @intFromFloat(d);
        if (noise(seed / 2, 17) + 0.4 < float(age) / 60) continue;
        const wide = @round(3 * @sin(d / 58 * std.math.pi) * noise(seed / 3, 3) + 0.6);
        const hot = age < 26 and noise(seed / 2, age / 4) > 0.55 + float(age) / 60;
        for (0..@intFromFloat(wide)) |k| {
            const row = ground + 2 - float(k);
            c.put(x - d, row, pick: {
                if (hot and k == 1) break :pick .orange;
                if (k == 0) break :pick .ink;
                break :pick .wine;
            });
        }
    }
}

/// the cone: white hot at the mouth, tongues that curl at its rim; it tears off from the mouth
/// and rolls on as smoke
fn blast(c: Canvas, at: [2]f64, age: usize) void {
    const long = 58 * ease.out(.expo, @min(1, float(age + 1) / 4));
    if (age >= 3) for (0..13) |k| {
        const go = ease.out(.cubic, @min(1, float(age - 3) / 24));
        const x = at[0] - 8 - float(k) * 4.4 - go * 9;
        const y = at[1] + 2 + pieces.jitter(k, 21) * 8 - go * (6 + 13 * noise(k, 22));
        const spent = float(age) / 34 + 0.28 * noise(k, 23) - 0.1;
        pieces.puff(c, x, y, 3.5 + 4.5 * noise(k, 24), spent, soot);
    };
    if (age < 13) {
        const eaten = float(age -| 3) / 10;
        var d: f64 = @floor(long * eaten);
        while (d < long) : (d += 1) {
            const u = d / long;
            const wave = @sin(d * 0.42 + float(age) * 1.3) * 2.2 * u;
            const tongue = noise(@intFromFloat(d / 3), age / 2) * 6 * u;
            const blunt = @sqrt(@max(0, 1 - std.math.pow(f64, u, 6)));
            const open = std.math.pow(f64, u, 0.75) * 17 * blunt;
            const h = 2 + open + tongue + wave;
            var dy = -h;
            while (dy <= h) : (dy += 1) {
                if (at[1] + dy * 0.9 > ground + 2) break;
                const e = @abs(dy) / h;
                const torn = noise(@intFromFloat(@abs(at[1] + dy) / 2), age / 2 + 90);
                if (u > 1 - 0.34 * torn) continue;
                const heat = e * 2.6 + u * 1.5 + float(age) * 0.22 - 0.5;
                const shade: usize = @intFromFloat(std.math.clamp(heat, 0, 4));
                const hole = noise(@intFromFloat(d / 2 + 40), @intFromFloat(h + dy / 2 + 60));
                if (age > 4 and hole < float(age - 4) / 8) continue;
                c.put(at[0] - d, at[1] + dy * 0.9, fire[shade]);
            }
        }
    }
    if (age < 3) pieces.spikes(c, at, 13 - float(age) * 3, age, fire[0..4]);
    for (0..9) |k| {
        const angle = std.math.pi + 0.15 + 0.75 * noise(k, 31);
        const go = pieces.flung(at, angle, 4 + 4 * noise(31, k), 0.2, float(age));
        if (go.lies) continue;
        const color: Color = pick: {
            if (age < 10) break :pick .sand;
            if (age < 20) break :pick .orange;
            break :pick .red;
        };
        pieces.sliver(c, go.at, angle - float(age) * 0.06, 3, &.{color});
    }
}

/// the knee through the grass: turf peels up ahead, two lines stay behind
fn slide(c: Canvas, x: f64, age: usize) void {
    const slow = @max(0, 1 - float(age) / 18);
    if (slow <= 0) return;
    pieces.clods(c, .{ x + 6, ground - 1 }, age, 7, 2.6, 41);
    for (0..4) |k| {
        const back = 3 + float(k) * 5;
        const rise = float(k) * 1.4 + float(age) * 0.15;
        const spent = float(age) / 18;
        pieces.puff(c, x - back, ground - 1 - rise, (3.4 - float(k) * 0.4), spent, pieces.earth);
    }
}

const mole_keys = [_]Key{
    .{ .move = "idle", .hold = 10 },
    .{ .move = "cn_push", .frame = 0, .hold = 5 },
    .{ .move = "cn_mole", .frame = 0, .hold = 8, .go = 5, .out = .cubic },
    .{ .move = "cn_mole", .frame = 1, .hold = 9 },
    .{ .move = "cn_mole", .frame = 2, .hold = 27 },
    .{ .move = "cn_deep", .frame = 0, .hold = 5 },
    .{ .move = "cn_mole", .frame = 3, .hold = 14 },
    .{ .move = "cn_push", .frame = 2, .hold = 6 },
} ++ cyborg_ideas.stand("idle", 4);

const guard = 94;
const prey = 138;

/// the shot goes into the earth, runs as a mound under the first crab and comes up under the
/// second, on the pull of his arm
pub fn mole(cast: Cast, out: []Canvas) !void {
    const poses = cyborg_ideas.plan(28, &mole_keys);
    const shot = start_of(&mole_keys, 3);
    const up = start_of(&mole_keys, 6);
    const hand = cast.mark("fist", poses[shot]);
    const hole = [2]f64{ hand[0] + 2, ground - 1 };
    for (out, 0..) |c, t| {
        const pose = poses[t];
        const dug = since(t, shot + 2);
        const head = if (dug) |age| run: {
            const u = @min(1, float(age) / float(up - shot - 2));
            break :run hole[0] + 4 + (prey - hole[0] - 4) * (0.45 * u + 0.55 * u * u);
        } else hole[0];
        if (dug) |age| tunnel(c, hole[0], head, t, age, t < up);
        const near = @max(0, 1 - @abs(head - guard) / 13);
        const over_it = if (dug != null and t < up) 6 * @sin(near * std.math.pi / 2.0) else 0;
        const risen = since(t, up);
        try pieces.mob(c, cast, t, .{ .x = guard, .lift = over_it });
        const thrown = if (risen) |age| tossed(age) else 0;
        const wobble = if (risen == null and head > prey - 12) @mod(float(t), 2) * 2 - 1 else 0;
        const drift = if (risen) |age| @min(12, float(age) * 0.45) else 0;
        try pieces.mob(c, cast, t, .{
            .x = prey + wobble + drift,
            .lift = thrown,
            .hurt = if (risen) |age| (if (age < 44) age / 5 else null) else null,
            .flash = if (risen) |age| age < 3 else false,
        });
        if (risen) |age| geyser(c, prey, age);
        cyborg_ideas.body(c, cast, pose, null);
        if (t >= 10 and t < shot) {
            const at = cast.mark("fist", pose);
            pieces.spikes(c, at, 3 + float(t - 10) * 0.2, t / 2, &.{ .snow, .sky, .blue });
        }
        if (since(t, shot)) |age| {
            if (age < 3) pieces.spikes(c, hole, 12 - float(age) * 3, age, &pieces.ion);
            pieces.clods(c, hole, age, 7, 3, 51);
            if (age < 16) for (0..4) |k| {
                const side: f64 = if (k % 2 == 0) -1 else 1;
                const x = hole[0] + side * (3 + float(k) * 1.5 + float(age) * 0.4);
                pieces.puff(c, x, ground - 2, 3.2, float(age) / 16, pieces.earth);
            };
        }
    }
}

fn tossed(age: usize) f64 {
    const a = float(age);
    if (age < 30) return 34 * 4 * (a + 1) / 31 * (1 - (a + 1) / 31);
    if (age < 38) return 5 * 4 * (a - 30) / 8 * (1 - (a - 30) / 8);
    return 0;
}

/// turned earth where it went, the mound at its head: grass on its back, light in its cracks
fn tunnel(c: Canvas, from: f64, head: f64, t: usize, age: usize, runs: bool) void {
    var x = from;
    while (x < head) : (x += 1) {
        const seed: usize = @intFromFloat(x);
        const behind = head - x;
        if (noise(seed / 3, 61) + 1.1 < float(age) / 64) continue;
        const rough = noise(seed / 2, 62);
        const high = @round(@max(0, 3 - behind / 10) * rough + rough * 1.4);
        c.put(x, ground + 1, .ink);
        for (0..@as(usize, @intFromFloat(high)) + 1) |k| {
            const lamp = behind < 18 and rough > 0.55 and k == 0;
            const top: Color = if (rough > 0.75) .lime else .rust;
            const color: Color = if (float(k) == high) top else .wine;
            c.put(x, ground - float(k), if (lamp) .sky else color);
        }
    }
    if (!runs) return;
    const tall = 8 + @sin(float(t) * 1.1);
    var dx: f64 = -10;
    while (dx <= 9) : (dx += 1) {
        const u = if (dx > 0) dx / 9.5 else dx / 11;
        const h = @round(tall * @sqrt(@max(0, 1 - u * u)));
        var k: f64 = 0;
        while (k <= h) : (k += 1) {
            const shade: Color = pick: {
                if (h - k < 1) break :pick .ink;
                if (h - k < 3) break :pick .lime;
                break :pick .green;
            };
            const seed: usize = @intFromFloat(dx + 20);
            const crack = noise(seed / 2, t / 3) > 0.7 and k < h - 2;
            c.put(head + dx, ground - k, pick: {
                if (crack) break :pick .sky;
                if (k < 2) break :pick .rust;
                break :pick shade;
            });
        }
    }
    pieces.clods(c, .{ head - 2, ground - 7 }, age % 8, 4, 2.2, age / 8);
}

/// earth and light straight up: columns of unequal height, the light first, falling back at
/// unequal speed
fn geyser(c: Canvas, x: f64, age: usize) void {
    if (age < 26) for (0..9) |k| {
        const off = float(k) - 4;
        const full = (1 - @abs(off) / 6.5) * 50 * (0.65 + 0.5 * noise(k, 71));
        const rise = ease.out(.expo, @min(1, float(age + 1) / 5));
        const sink = @max(0, float(age) - 6 - 5 * noise(k, 72)) / 12;
        const h = full * rise * @max(0, 1 - sink * sink);
        var y: f64 = 0;
        while (y < h) : (y += 1) for (0..3) |w| {
            const at = x + off * 2.6 * (1 + y / 70) + float(w) - 1;
            const u = y / @max(h, 1);
            const inner = @abs(off) < 2.2;
            const seed = noise(@intFromFloat(y / 3 + float(age)), k * 3 + w);
            const light: Color = pick: {
                if (age < 4) break :pick .snow;
                if (seed > 0.45) break :pick .sky;
                break :pick .blue;
            };
            const soil: Color = if (seed > 0.62) .rust else .wine;
            if (u > 0.75 and seed < u - 0.45) continue;
            c.put(at, ground - y, if (inner and u < 1 - float(age) / 22) light else soil);
        };
    };
    if (age < 4) pieces.spikes(c, .{ x, ground - 2 }, 20 - float(age) * 3, age / 2, &pieces.ion);
    pieces.clods(c, .{ x, ground - 6 }, age, 13, 5.4, 73);
    pieces.clods(c, .{ x + 4, ground - 24 }, age, 7, 4, 74);
    if (age > 2 and age < 34) for (0..8) |k| {
        const side: f64 = if (k % 2 == 0) -1 else 1;
        const go = ease.out(.cubic, float(age) / 34);
        const at = x + side * (6 + go * (6 + float(k) * 2.4));
        const y = ground - 2 - noise(k, 75) * 7 * go;
        pieces.puff(c, at, y, 2.6 + 2.6 * noise(k, 76), float(age) / 34, pieces.earth);
    };
}

const fence_keys = [_]Key{
    .{ .move = "idle", .hold = 6 },
    .{ .move = "cn_push", .frame = 0, .hold = 6 },
    .{ .move = "cn_push", .frame = 1, .hold = 5, .go = -2 },
    .{ .move = "cn_clap", .frame = 3, .hold = 4, .go = -2 },
    .{ .move = "cn_push", .frame = 1, .hold = 5, .go = -2 },
    .{ .move = "cn_clap", .frame = 3, .hold = 8, .go = -2 },
    .{ .move = "cn_flick", .frame = 2, .hold = 44 },
    .{ .move = "cn_flick", .frame = 3, .hold = 16, .go = -3, .out = .cubic },
} ++ cyborg_ideas.stand("idle", 4);

const far_foot = [2]f64{ 92, 45 };
const near_foot = [2]f64{ 110, 63 };
const pole = 19;

/// two stakes shot into the ground, one behind their path, one before it: a line of current
/// stands between, the crabs run into it and hang there; his fist closes, the stakes snap together
pub fn fence(cast: Cast, out: []Canvas) !void {
    const poses = cyborg_ideas.plan(46, &fence_keys);
    const shots = [2]usize{ start_of(&fence_keys, 2), start_of(&fence_keys, 4) };
    const live = shots[1] + 9;
    const snap = start_of(&fence_keys, 7) + 1;
    const caught = 54;
    const mid = [2]f64{ (far_foot[0] + near_foot[0]) / 2, ground };
    for (out, 0..) |c, t| {
        const pose = poses[t];
        const closing = if (since(t, snap)) |age| @min(1, float(age + 1) / 4) else 0;
        const shut = closing * closing;
        const far = pieces.between(far_foot, .{ mid[0] + 1, mid[1] - 1 }, shut);
        const near = pieces.between(near_foot, .{ mid[0] + 3, mid[1] + 1 }, shut);
        const stands = t < snap + 5;
        if (t >= live and stands) pieces.shine(c, mid[0], 20, .sky);
        if (stands) stake(c, cast, poses[shots[0]], t, shots[0], far);
        if (t >= live and stands) wires(c, far, near, t, .far);
        for ([2]f64{ 0, 19 }, 0..) |behind, k| {
            const stop = mid[0] + 9 + behind;
            const meets = caught + k * 11;
            const x = stop + 1.5 * float(meets -| t);
            const held = t >= meets and t < snap + 4;
            const blown = if (since(t, snap + 4)) |age|
                ease.out(.cubic, @min(1, float(age + 1) / 12))
            else
                0;
            const shake: f64 = if (held and t % 2 == 0) 1 else 0;
            const lift = if (since(t, snap + 4)) |age| hop: {
                const u = @min(1, float(age) / 14);
                break :hop 13 * 4 * u * (1 - u);
            } else 0;
            const hot = held and (t - meets) % 9 < 2;
            try pieces.mob(c, cast, t, .{
                .x = x + shake + blown * (16 + 4 * float(k)),
                .lift = lift,
                .walks = t < meets,
                .hurt = pick: {
                    if (held) break :pick 3 + (t / 3) % 3;
                    if (blown > 0 and t < snap + 30) break :pick 6;
                    break :pick null;
                },
                .flash = hot or (t >= snap + 4 and t < snap + 7),
            });
            if (held) {
                pieces.crackle(c, .{ stop, ground - 8 }, t + k, 2, &.{ .snow, .sky });
            }
        }
        if (t >= caught + 11 and t < snap + 4) pieces.bolt(c, .{ mid[0] + 12, ground - 12 }, .{
            mid[0] + 26, ground - 13,
        }, t / 2, 6, &.{ .snow, .sky });
        if (t >= live and stands) wires(c, far, near, t, .near);
        if (stands) stake(c, cast, poses[shots[1]], t, shots[1], near);
        cyborg_ideas.body(c, cast, pose, null);
        if (t >= snap - 8 and t < snap + 8) {
            const power = 1 - @abs(float(t) - float(snap)) / 9;
            pieces.ion_front(c, cast, pose, t, .{ .power = power, .colors = pieces.ion });
        }
        for (shots) |at| if (since(t, at)) |age| if (age < 4) {
            const hand = cast.mark("fist", poses[at + 1]);
            pieces.spikes(c, .{ hand[0] + 4, hand[1] }, 7 - float(age) * 1.4, age, &pieces.ion);
        };
        if (since(t, snap + 4)) |age| {
            const at = [2]f64{ mid[0] + 4, ground - 9 };
            if (age < 5) pieces.spikes(c, at, 23 - float(age) * 3.4, age / 2, &pieces.ion);
            if (age > 1 and age < 9) for (0..6) |k| {
                const a = -std.math.pi * float(k) / 5 + pieces.jitter(k, 81) * 0.2;
                const d = 12 + float(age) * 2.2;
                const from = [2]f64{ at[0] + @cos(a) * d, at[1] + @sin(a) * d };
                const to = [2]f64{ from[0] + @cos(a) * 9, from[1] + @sin(a) * 9 };
                const lanes: []const Color = if (age < 6) &.{ .snow, .sky } else &.{.blue};
                pieces.bolt(c, from, to, k + age / 2, 3, lanes);
            };
            for (0..2) |k| {
                const angle: f64 = if (k == 0) -2.0 else -1.2;
                const go = pieces.flung(at, angle, 3.4, 0.28, float(age));
                if (age > 34) continue;
                const turn = if (go.lies) 0.15 else float(age) * 0.5;
                pieces.sliver(c, go.at, turn, 13, &.{ .snow, .sand, .wine });
            }
            pieces.clods(c, .{ at[0], ground - 2 }, age, 8, 3.4, 82);
        }
    }
}

fn stake(c: Canvas, cast: Cast, from: cyborg_ideas.Pose, t: usize, shot: usize, foot: [2]f64) void {
    const age = since(t, shot) orelse return;
    const flies = 5;
    if (age < flies) {
        const hand = cast.mark("fist", from);
        const u = float(age + 1) / flies;
        const top = [2]f64{ foot[0], foot[1] - 8 };
        var at = pieces.between(.{ hand[0] + 6, hand[1] }, top, u);
        at[1] -= 9 * 4 * u * (1 - u);
        const tilt = u * std.math.pi / 2.0;
        pieces.sliver(c, at, tilt, 14, &.{ .snow, .sand, .wine });
        return;
    }
    const still = @max(0, 2 - float(age - flies) / 4);
    const sway = @sin(float(age) * 2) * still;
    const sunk = @max(0, 3 - float(age - flies));
    form_fx.shade(c, foot[0], foot[1] + 1, 4);
    const tip = [2]f64{ foot[0] + sway, foot[1] - pole - sunk };
    c.line(foot[0], foot[1], tip[0], tip[1], &.{ .snow, .orange, .wine });
    c.line(foot[0] - 2, foot[1] - 6, foot[0] + 2, foot[1] - 6, &.{.ink});
    c.line(tip[0] - 2, tip[1] + 5, tip[0] + 2, tip[1] + 5, &.{.ink});
    c.disc(tip[0], tip[1], 2.4, .navy, 1);
    c.disc(tip[0], tip[1], 1.5, if (t % 4 < 2) .snow else .sky, 1);
    pieces.clods(c, foot, age - flies, 5, 2.2, shot);
}

/// three wires, the far half behind the crabs, the near half before them
fn wires(c: Canvas, far: [2]f64, near: [2]f64, t: usize, half: enum { far, near }) void {
    const mid = pieces.between(far, near, 0.5);
    for ([3]f64{ 7, 12, 17 }, 0..) |up, k| {
        const a = if (half == .far) far else mid;
        const b = if (half == .far) mid else near;
        const from = [2]f64{ a[0], a[1] - up };
        const to = [2]f64{ b[0], b[1] - up };
        const bright = (t / 2 + k) % 3 == 0;
        const lanes: []const Color = if (bright) &.{ .snow, .sky } else &.{ .sky, .blue };
        pieces.bolt(c, from, to, t / 2 * 3 + k, 3, lanes);
    }
}
