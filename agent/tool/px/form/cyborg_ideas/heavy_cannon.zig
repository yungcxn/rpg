//! the cannon's heavy, three ways: a ball hung in the air to strike, the blast behind him, none

const std = @import("std");
const palette = @import("palette");
const Canvas = @import("../Canvas.zig");
const form_fx = @import("../fx.zig");
const charge = @import("../cannon/charge.zig");
const open = @import("../cannon/open.zig");
const cannon_shot = @import("../cannon/shot.zig");
const cannon_hit = @import("../cannon/hit.zig");
const ease = @import("engine:ease.zig");
const cyborg_ideas_wheel = @import("wheel.zig");
const cyborg_ideas = @import("../cyborg_ideas.zig");

const float = form_fx.float;
const Cast = cyborg_ideas.Cast;
const Key = cyborg_ideas.Key;
const since = cyborg_ideas.since;
const ground = form_fx.ground;

const wind_colors = [_]palette.Color{ .snow, .sand, .orange };

fn brace(comptime beats: usize) [beats]Key {
    var out: [beats]Key = undefined;
    for (&out, 0..) |*key, i| key.* = .{ .move = "brace", .frame = i % 2, .hold = 4 };
    return out;
}

// the wind drawn in past the muzzle and the ember growing in it, the settled charge look
fn load(c: Canvas, cast: Cast, pose: cyborg_ideas.Pose, t: usize, age: usize) void {
    const at = cast.mark("fist", pose);
    const x = at[0] + 3;
    const y = at[1] - 1;
    charge.wind(c, t, x, y, 3 + age / 4, 22, &wind_colors, 2);
    form_fx.ragged(c, x, y, 1 + float(age) * 0.12, 0.5, .orange, t, 1);
    c.disc(x, y, 0.5 + float(age) * 0.07, .sand, 1);
    c.put(x, y, .snow);
}

const hung_start = 24;
const hung_keys = brace(5) ++ [_]Key{
    .{ .move = "cannon", .frame = 2, .hold = 4 },
    .{ .move = "cannon", .frame = 3, .hold = 6, .go = -2 },
    .{ .move = "cannon", .frame = 5, .hold = 6 },
    .{ .move = "idle", .frame = 0, .hold = 10 },
    .{ .move = "fist", .frame = 0, .hold = 5, .go = 4 },
    .{ .move = "fist", .frame = 1, .hold = 5 },
    .{ .move = "fist", .frame = 2, .hold = 7 },
    .{ .move = "fist", .frame = 3, .hold = 2, .go = 14 },
    .{ .move = "fist", .frame = 4, .hold = 4 },
    .{ .move = "fist", .frame = 5, .hold = 6 },
    .{ .move = "fist", .frame = 6, .hold = 5 },
    .{ .move = "fist", .frame = 7, .hold = 4 },
} ++ cyborg_ideas.stand("idle", 4);
const out_at = cyborg_ideas.start_of(&hung_keys, 5);
const swap_at = cyborg_ideas.start_of(&hung_keys, 8);
const struck_at = cyborg_ideas.start_of(&hung_keys, 13);
const squashed = 3;

/// the ball stays ahead of him, turning, lighting the grass; he swaps and punches it away
pub fn hung(cast: Cast, out: []Canvas) !void {
    const poses = cyborg_ideas.plan(hung_start, &hung_keys);
    const from = cast.mark("fist", poses[out_at]);
    const hang = [2]f64{ from[0] + 20, from[1] - 2 };
    const speed = 7;
    const mob = 150;
    const hit = struck_at + squashed + @as(usize, @intFromFloat((mob - 8 - hang[0]) / speed));
    for (out, 0..) |c, t| {
        const pose = poses[t];
        const flying = since(t, struck_at + squashed);
        const gone = if (flying) |age| float(age) * speed else 0;
        const standing = t >= out_at and flying == null;
        const swell = @min(1, float(t -| out_at) / 6);
        if (standing) light(c, hang[0], 18 * swell, t);
        if (flying) |age| scorch(c, hang[0], @min(gone, 176), age);
        const come = @max(mob, 176 - 0.6 * float(t -| 20));
        if (t < hit and come > mob) {
            try cyborg_ideas.crab_coming(c, cast, t, come);
        } else _ = try cyborg_ideas.crab(c, cast, t, mob, &.{.{ .at = hit, .push = 16 }});
        cyborg_ideas.body(c, cast, pose, if (since(t, swap_at)) |age| if (age < 2) .{
            .solid = .snow,
            .x = pose.x + 5,
            .y = ground - 12,
            .radius = 6,
        } else null else null);
        if (t < out_at) load(c, cast, pose, t, t);
        if (since(t, out_at)) |age| {
            if (age < 4) open.frame(c, 3, age * 2 / 3, from[0] + 4, from[1] - 1, t);
        }
        if (standing) {
            const u = ease.out(.quart, swell);
            const bob = if (swell >= 1) @round(@sin(float(t) * 0.22)) else 0;
            const x = from[0] + 6 + (hang[0] - from[0] - 6) * u;
            if (since(t, struck_at)) |age| {
                flat(c, hang[0], hang[1], age);
            } else ball(c, x, hang[1] + bob, t);
        }
        if (flying) |age| {
            // the ring of air stays where the fist met it
            if (age < 12) for (0..2) |k| form_fx.loop(
                c,
                hang[0] + 2 + float(k) * 4,
                hang[1],
                2 + float(age) * 0.4,
                8 + float(age) * 1.2 - float(k) * 3,
                if (age < 5) .snow else .sky,
                if (age < 3) 0 else 5,
                float(k),
            );
            const x = hang[0] + gone;
            if (x < 210) open.comet(c, x, hang[1], age, 1.7, 12 + @min(26, float(age) * 6));
        }
        if (since(t, hit)) |age| if (age < 26) {
            cannon_hit.frame(c, 3, age * 2 / 3, mob - 4, hang[1], 13);
        };
    }
}

/// the hung ball: fire rolling over itself, a lick thrown off now and then
fn ball(c: Canvas, x: f64, y: f64, t: usize) void {
    const spin = float(t) * 0.35;
    form_fx.ragged(c, x, y, 7, 0.9, .red, t / 2, 1);
    c.disc(x, y, 5.8, .orange, 1);
    for (0..3) |k| {
        const a = spin + float(k) * std.math.tau / 3;
        for (0..5) |s| {
            const b = a + float(s) * 0.24;
            const r = 4.6 - float(s) * 0.5;
            c.disc(x + @cos(b) * r, y + @sin(b) * r, 0.9, .sand, 1);
        }
    }
    c.disc(x, y, 2.4, .sand, 1);
    c.disc(x, y, 1.4, .snow, 1);
    for (0..4) |k| {
        const life = float((t + k * 5) % 18);
        const a = 2.1 * float(k) + float((t + k * 5) / 18);
        const r = 9 + life * 0.4;
        const px = x + @cos(a + life * 0.12) * r;
        const py = y + @sin(a + life * 0.12) * r * 0.8;
        const color: palette.Color = if (life < 9) .sand else .orange;
        c.line(px, py, px - @sin(a) * 2, py + @cos(a) * 2, &.{color});
    }
}

// struck: a disc on the fist
fn flat(c: Canvas, x: f64, y: f64, age: usize) void {
    const thin = 3 - float(age) * 0.4;
    form_fx.oval(c, x + 2, y, thin + 1.4, 12, .red, 1);
    form_fx.oval(c, x + 2, y, thin, 10.5, .orange, 1);
    form_fx.oval(c, x + 2, y, thin - 0.8, 8, .sand, 1);
    form_fx.oval(c, x + 2, y, thin - 1.4, 5.5, .snow, 1);
    for (0..6) |k| {
        const a = -1.2 + float(k) * 0.48;
        form_fx.ray(c, x - 4, y, std.math.pi + a, 5 + float(age) * 3, &.{ .snow, .sand });
    }
}

fn light(c: Canvas, x: f64, r: f64, t: usize) void {
    if (r < 1) return;
    const reach = r + @sin(float(t) * 0.3);
    for (0..c.h) |row| for (0..c.w) |col| {
        const px = float(col);
        const py = float(row);
        const d = std.math.hypot(px - x, (py - ground) * 2.6) / reach;
        if (d > 1) continue;
        const index = c.px[row * c.w + col];
        const grass = index == @backingInt(palette.Color.green);
        if (!grass and index != @backingInt(palette.Color.lime)) continue;
        if (d < 0.45) {
            c.set(col, row, if (Canvas.keep_at(px, py, 0.55 - d * 0.6)) .sand else .lime);
        } else if (Canvas.keep_at(px, py, 1.4 * (1 - d))) c.set(col, row, .lime);
    };
}

/// the furrow under its flight
fn scorch(c: Canvas, x: f64, far: f64, age: usize) void {
    var d: f64 = 4;
    while (d < far) : (d += 1) {
        const old = float(age) - d / 7;
        if (old > 40) continue;
        const cooled: palette.Color = if (old < 9) .rust else .wine;
        const color: palette.Color = if (old < 4) .orange else cooled;
        if (Canvas.keep_at(x + d, ground, 1.2 - old / 34)) c.put(x + d, ground, color);
        if (old < 14 and Canvas.keep_at(x + d, ground + 1, 0.5)) c.put(x + d, ground + 1, .wine);
    }
}

const back_keys = [_]Key{
    .{ .move = "idle", .hold = 6 },
    .{ .move = "back", .frame = 0, .hold = 26 },
    .{ .move = "back", .frame = 1, .hold = 5, .go = 34 },
    .{ .move = "back", .frame = 2, .hold = 8, .go = 22, .out = .cubic },
    .{ .move = "back", .frame = 3, .hold = 6, .go = 5, .out = .cubic },
} ++ cyborg_ideas.stand("idle", 7);

/// the cannon turned round: the blast hits what is behind him and throws him ahead
pub fn backblast(cast: Cast, out: []Canvas) !void {
    const poses = cyborg_ideas.plan(74, &back_keys);
    const go = cyborg_ideas.start_of(&back_keys, 2);
    const muzzle = cast.mark("fist", poses[go - 1]);
    for (out, 0..) |c, t| {
        const pose = poses[t];
        const fired = since(t, go);
        _ = try cyborg_ideas.crab(c, cast, t, 34, &.{.{ .at = go + 1, .push = -14 }});
        if (fired) |age| if (age < 13) for (1..4) |back| {
            const from = poses[@max(go, t -| back * 3)];
            if (from.x >= pose.x - 3) continue;
            const colors = [3]palette.Color{ .sand, .orange, .red };
            const rig = cast.rig(from.move);
            const keep = 0.75 - 0.15 * float(back);
            form_fx.ghost(c, rig, from.frame, from.x, ground, colors[back - 1], keep);
        };
        cyborg_ideas.body(c, cast, pose, null);
        if (cyborg_ideas.is(pose.move, "back") and fired == null) {
            const at = [2]f64{ muzzle[0] - 5, muzzle[1] - 1 };
            const age = t - 6;
            charge.wind(c, t, at[0], at[1], 3 + age / 4, 22, &wind_colors, 2);
            form_fx.ragged(c, at[0], at[1], 1 + float(age) * 0.12, 0.5, .orange, t, 1);
            c.disc(at[0], at[1], 0.5 + float(age) * 0.07, .sand, 1);
        }
        if (fired) |age| if (age < 22) blast(c, muzzle[0] - 5, muzzle[1] - 1, age);
        if (since(t, go + 13)) |age| if (age < 10) for (0..4) |k| {
            const r = 2.4 - float(age) * 0.2;
            const x = pose.x + 8 - float(k) * 5 + float(age) * 0.4;
            if (r > 0.6) form_fx.ragged(c, x, ground - r, r, 0.6, .rust, k + t / 2, 0.8);
        };
    }
}

/// a cone of fire to the left, torn from its root
fn blast(c: Canvas, x: f64, y: f64, age: usize) void {
    const grown = ease.out(.quart, @min(1, float(age + 1) / 5));
    const long = 46 * grown;
    const eaten = float(age -| 3) / 19;
    var d: f64 = @floor(long * eaten);
    while (d < long) : (d += 1) {
        const u = d / long;
        const seed: usize = @intFromFloat(d);
        const ragged = (form_fx.noise(seed / 2, age / 2) - 0.5) * 3;
        const h = 1 + 12 * @min(1, (d - long * eaten + 1) / 9) * @sqrt(1 - u * u * 0.85) + ragged;
        var dy = -h;
        while (dy <= h) : (dy += 1) {
            if (y + dy > ground) break;
            const e = @abs(dy) / @max(h, 0.5) + u * 0.5 + float(age) * 0.05;
            const core: palette.Color = if (e < 0.45) .snow else .sand;
            const rim: palette.Color = if (e < 1.15) .orange else .red;
            const color = if (e < 0.8) core else rim;
            if (age > 6 and !Canvas.keep_at(x - d, y + dy, 1.5 - eaten - u * 0.5)) continue;
            c.put(x - d, y + dy, color);
        }
    }
}

const today_keys = brace(8) ++ [_]Key{
    .{ .move = "cannon", .frame = 2, .hold = 4 },
    .{ .move = "cannon", .frame = 3, .hold = 6, .go = -3 },
    .{ .move = "cannon", .frame = 5, .hold = 6 },
    .{ .move = "cannon", .frame = 7, .hold = 6 },
} ++ cyborg_ideas.stand("idle", 7);

/// no heavy of its own: the held light as settled, level 3
pub fn today(cast: Cast, out: []Canvas) !void {
    const poses = cyborg_ideas.plan(28, &today_keys);
    const fire = cyborg_ideas.start_of(&today_keys, 8);
    const at = cast.mark("fist", poses[fire]);
    const from = [2]f64{ at[0] + 4, at[1] - 1 };
    const mob = 112;
    const hit = fire + 4 + cyborg_ideas_wheel.frames_to(3, mob - 10 - from[0]);
    for (out, 0..) |c, t| {
        const pose = poses[t];
        _ = try cyborg_ideas.crab(c, cast, t, mob, &.{.{ .at = hit, .push = 12 }});
        cyborg_ideas.body(c, cast, pose, null);
        const age = since(t, fire) orelse {
            load(c, cast, pose, t, @min(t, 24));
            continue;
        };
        if (age < 4) {
            open.frame(c, 3, age * 2 / 3, from[0], from[1], t);
        } else if (since(t, hit)) |gone| {
            cannon_shot.end(c, 3, gone * 2 / 3, mob - 6, from[1]);
        } else {
            const far = cyborg_ideas_wheel.flown(3, age - 4);
            const v = if (age > 4) far - cyborg_ideas_wheel.flown(3, age - 5) else 0;
            cannon_shot.fly(c, 3, age, from[0] + far, from[1], v * 1.5);
        }
    }
}
