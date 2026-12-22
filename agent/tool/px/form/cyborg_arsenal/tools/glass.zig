//! the glass pipe: molten glass, a whip, a spike, then he blows the crab into a bottle

const std = @import("std");
const palette = @import("palette");
const ease = @import("engine:ease.zig");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const kit = @import("kit.zig");

const float = kit.float;
const since = kit.since;
const ground = kit.ground;

const move = "tl_glass";
const keys = [_]kit.Key{
    .{ .move = "idle", .hold = 6 },
    .{ .move = move, .frame = 0, .hold = 16 },
    .{ .move = move, .frame = 1, .hold = 5, .go = -2, .out = .cubic },
    .{ .move = move, .frame = 2, .hold = 11, .go = 9, .out = .quart },
    .{ .move = move, .frame = 3, .hold = 5, .go = -1 },
    .{ .move = move, .frame = 4, .hold = 10, .go = 14, .out = .quart },
    .{ .move = move, .frame = 5, .hold = 10, .go = -16, .out = .cubic },
    .{ .move = move, .frame = 6, .hold = 10, .go = 1 },
    .{ .move = move, .frame = 7, .hold = 13, .go = 2 },
    .{ .move = move, .frame = 0, .hold = 14, .go = -4, .out = .cubic },
    .{ .move = move, .frame = 8, .hold = 18, .go = 4, .out = .quart },
} ++ cyborg_ideas.stand("idle", 2);

fn at_key(index: usize) usize {
    return cyborg_ideas.start_of(&keys, index);
}

const shown_at = at_key(1);
const lash_at = at_key(3);
const stab_at = at_key(5);
const breath_at = at_key(6);
const blow_at = at_key(7);
const free_at = at_key(9);
const tap_at = at_key(10) + 2;
const stand_at = at_key(11);
const mob = 104;
const melt = [_]kit.Color{ .snow, .sand, .orange, .red };
const warm = [_]kit.Color{ .snow, .peach, .pink, .purple };
const cool = [_]kit.Color{ .snow, .sky, .blue, .navy };

pub fn draw(cast: kit.Cast, out: []Canvas) !void {
    const poses = cyborg_ideas.plan(44, &keys);
    const layer = try kit.fresh(cast);
    for (out, 0..) |c, t| {
        const pose = poses[t];
        const hand = kit.hand_of(cast, pose, .{});
        const aim = aim_of(t);
        const tip = kit.polar(hand, aim, 12 * grown(t));
        if (t >= breath_at and t < free_at) kit.glow(c, tip[0] + 4, 20, .sand);
        try crab(c, cast, t);
        if (t >= blow_at + 2 and t < tap_at) bubble(c, layer, tip, t);
        kit.figure(c, cast, pose, .{});
        if (t >= shown_at and t < stand_at) {
            thread(c, layer, tip, t);
            pipe(layer, hand, aim, t);
            kit.lay(c, layer, .ink, 63);
        }
        effects(c, layer, tip, t);
    }
}

fn crab(c: Canvas, cast: kit.Cast, t: usize) !void {
    var x: f64 = mob - 8;
    var how: kit.Mob = .{};
    for ([2]usize{ lash_at + 2, stab_at + 1 }) |hit| if (since(t, hit)) |age| {
        x += 4 * ease.out(.cubic, float(age) / 6);
        if (age < 9) how = .{ .hurt = age / 3, .flash = age < 2 };
    };
    if (t >= blow_at + 8 and t < tap_at) {
        // it beats on the glass, slower and slower, then stands
        how.hurt = if (t < free_at) t / 3 % 2 else 0;
    }
    if (since(t, tap_at)) |age| {
        x += 0.8 * @min(float(age), 14);
        const up = kit.toss(float(age), 2.7, 0.4);
        how = .{ .lift = up, .hurt = if (up > 0) 1 else null, .flash = age < 2 };
    }
    try kit.crab(c, cast, t, x, how);
}

fn grown(t: usize) f64 {
    if (t < shown_at) return 0;
    if (t + 6 > stand_at) return float(stand_at -| t) / 6;
    return ease.out(.cubic, float(t - shown_at + 1) / 8);
}

fn aim_of(t: usize) f64 {
    if (t < lash_at - 5) return -24 + 60 * @max(0, float(t -| (shown_at + 9)) / 7);
    if (t < lash_at) return 200;
    if (t < stab_at - 5) return 4;
    if (t < stab_at) return -150;
    if (t < breath_at) return 0;
    if (t < blow_at) return -38;
    if (t < free_at) return 6;
    return if (t < tap_at - 2) -30 else 0;
}

// steel in three lengths, a brass mouth piece, the gob at its end
fn pipe(c: Canvas, hand: [2]f64, aim: f64, t: usize) void {
    const out = grown(t);
    const age = float(t - shown_at);
    for (0..3) |k| {
        const from = kit.polar(hand, aim, 4 * float(k) * out - 2);
        const to = kit.polar(hand, aim, 4 * float(k + 1) * out);
        kit.bar(c, from, to, 3 - 0.6 * float(k), 2.6 - 0.6 * float(k), &.{ .sky, .purple });
        c.put(from[0], from[1], .sand);
    }
    const tip = kit.polar(hand, aim, 12 * out);
    if (age < 7 or t >= free_at) return;
    const fed: f64 = if (t >= breath_at and t < blow_at) 1 + float(t - breath_at) * 0.16 else 1;
    if (t >= lash_at and t < breath_at and t < stab_at + 9) return;
    if (t >= blow_at) return;
    const r = 2.7 * @min(1, (age - 6) / 4) * fed;
    const sag = 1 + @sin(float(t) * 0.4) * 0.6;
    c.disc(tip[0], tip[1] + sag, r, .red, 1);
    c.disc(tip[0], tip[1] + sag * 0.6, r * 0.8, .orange, 1);
    c.disc(tip[0] - 0.4, tip[1], r * 0.55, .sand, 1);
    c.put(tip[0] - 1, tip[1] - 1, .snow);
}

// the whip: glass that runs, bends and sets; the spike: the same glass gone hard
fn thread(c: Canvas, layer: Canvas, tip: [2]f64, t: usize) void {
    if (since(t, lash_at)) |age| if (age < 14 and t < stab_at - 5) {
        const reach = ease.out(.quart, float(age + 1) / 4);
        const end = [2]f64{ tip[0] + (mob - 10 - tip[0]) * reach + 6, ground - 9 };
        const sunk = @min(ground + 4, 8 + 7 * float(age -| 3));
        const via = [2]f64{ tip[0] + 14, if (age < 3) -14 else sunk };
        const ramp: []const kit.Color = pick: {
            if (age < 4) break :pick &melt;
            if (age < 7) break :pick &warm;
            break :pick &cool;
        };
        var u: f64 = 0;
        while (u <= 1) : (u += 0.004) {
            const p = kit.bend(tip, via, end, u);
            const bead = @max(0, @sin(u * 26 - float(age)));
            const fat = 1.4 + 3.6 * u * u + bead * 1.4;
            if (p[1] > ground) continue;
            layer.disc(p[0], p[1], fat / 2, ramp[if (u < 0.5) 2 else 1], 1);
            layer.put(p[0], p[1] - fat / 4, ramp[0]);
        }
        if (age > 7) kit.tear(layer, 0.15 * float(age - 7), 4);
        kit.lay(c, layer, ramp[3], ground + 1);
    };
    if (since(t, stab_at)) |age| if (age < 9) {
        const root = tip;
        const end = [2]f64{ tip[0] + 25, tip[1] + 1 };
        if (age < 4) {
            kit.bar(layer, root, end, 6, 0.8, &.{ .snow, .sky, .blue });
            kit.bar(layer, .{ root[0] - 34, root[1] }, root, 0.8, 5, &.{ .snow, .sky });
            if (age > 1) kit.tear(layer, 0.16, age);
        } else {
            const stub = [2]f64{ root[0] + 8 - float(age), root[1] };
            kit.bar(layer, root, stub, 5, 2, &.{ .snow, .sky });
        }
        kit.lay(c, layer, .navy, 63);
    };
}

const Shape = struct { at: [2]f64, rx: f64, ry: f64 };

fn blown(tip: [2]f64, t: usize) Shape {
    const age = float(t - blow_at - 2);
    // two breaths: it swells, sinks back a little, swells round the crab
    const u = if (age < 9)
        0.45 * ease.out(.cubic, age / 8) - 0.05 * @max(0, age - 7)
    else
        0.36 + 0.64 * ease.out(.cubic, (age - 9) / 10);
    const wob = @sin(float(t) * 0.7) * 1.3 * (1 - @min(1, float(t -| free_at) / 5));
    const rx = 2 + 17 * u + wob;
    const ry = 2 + 14 * u - wob;
    const over = @min(1, @max(0, (u - 0.3) / 0.5));
    const free = [2]f64{ tip[0] + rx, tip[1] + 2 };
    return .{ .at = kit.mix(free, .{ mob, ground + 1 - ry }, over), .rx = rx, .ry = ry };
}

fn bubble(c: Canvas, layer: Canvas, tip: [2]f64, t: usize) void {
    const shape = blown(tip, t);
    const chill = float(t - blow_at) / float(free_at - blow_at + 6);
    const ramp: []const kit.Color = pick: {
        if (chill < 0.45) break :pick &melt;
        if (chill < 0.85) break :pick &warm;
        break :pick &cool;
    };
    const set = chill >= 0.85;
    const x0: usize = @intFromFloat(@max(0, shape.at[0] - shape.rx - 1));
    const y0: usize = @intFromFloat(@max(0, shape.at[1] - shape.ry - 1));
    for (y0..@min(c.h, y0 + 34)) |y| for (x0..@min(c.w, x0 + 42)) |x| {
        const dx = (float(x) - shape.at[0]) / shape.rx;
        const dy = (float(y) - shape.at[1]) / shape.ry;
        const d = std.math.hypot(dx, dy);
        if (d > 1 or float(y) > ground + 1) continue;
        const under = c.px[y * c.w + x];
        const grass = under == @backingInt(kit.Color.green) or under == @backingInt(kit.Color.lime);
        if (set and !grass) c.set(x, y, palette.cold[under]);
        // thick below where the glass runs together, a bright rim, light caught inside
        const low = dy > 0.55 and d > 0.72;
        if (d > 0.9) {
            layer.set(x, y, if (dx + dy < -0.5) ramp[0] else ramp[1]);
        } else if (low or d > 0.8 and dx > 0) {
            layer.set(x, y, ramp[2]);
        } else if (grass and Canvas.keep_at(float(x), float(y), if (set) 0.4 else 0.55)) {
            layer.set(x, y, ramp[if (dy < 0) 1 else 2]);
        }
    };
    // the window mirrored in it, bent along the wall, and its small twin across
    for (0..10) |k| {
        if (k == 6) continue;
        const a = std.math.degreesToRadians(196 + 7.5 * float(k));
        for ([3]f64{ 0.62, 0.7, 0.77 }) |far| layer.put(
            shape.at[0] + @cos(a) * shape.rx * far,
            shape.at[1] + @sin(a) * shape.ry * far,
            .snow,
        );
        const b = std.math.degreesToRadians(30 + 4 * float(k));
        const twin = [2]f64{ @cos(b) * shape.rx * 0.7, @sin(b) * shape.ry * 0.7 };
        layer.put(shape.at[0] + twin[0], shape.at[1] + twin[1], ramp[0]);
    }
    if (t < free_at + 2) {
        const mouth = [2]f64{ shape.at[0] - shape.rx * 0.93, shape.at[1] - shape.ry * 0.1 };
        kit.bar(layer, tip, mouth, 3, 6, &.{ ramp[0], ramp[1], ramp[2] });
    }
    // it cools with a tick here and there: fine cracks
    if (since(t, free_at + 5)) |age| for (0..4) |k| {
        if (age < k * 2) continue;
        var p = [2]f64{ shape.at[0] - shape.rx * 0.9, shape.at[1] - 2 };
        for (0..@min(5, 1 + (age - k * 2))) |n| {
            const turn = (float(k) - 1.5) * 34 + (kit.noise(n + k * 5, 3) - 0.5) * 90;
            const next = kit.polar(p, turn, 6);
            const inside = std.math.hypot(
                (next[0] - shape.at[0]) / shape.rx,
                (next[1] - shape.at[1]) / shape.ry,
            ) < 0.95;
            if (inside) layer.line(p[0], p[1], next[0], next[1], &.{.snow});
            p = next;
        }
    };
    kit.lay(c, layer, ramp[3], ground + 2);
}

fn effects(c: Canvas, layer: Canvas, tip: [2]f64, t: usize) void {
    if (since(t, shown_at + 7)) |age| kit.click(c, tip, age, .snow);
    // drops of melt fall and hiss out
    for (0..16) |back| {
        const born = t -| back;
        const early = born > shown_at + 9 and born < lash_at;
        const late = born >= breath_at and born < free_at;
        if (!early and !late or born % 5 != 0) continue;
        const y = tip[1] + 3 + 0.35 * float(back * back);
        if (y < ground) {
            c.put(tip[0], y, .sand);
            c.put(tip[0], y - 1, .orange);
        } else form_fx.oval(c, tip[0], ground + 1, 2, 1, if (back < 13) .orange else .rust, 1);
    }
    // the breath drawn in past the pipe
    if (t >= breath_at and t < blow_at) for (0..6) |k| {
        const run = float((t + k * 3) % 9);
        const steep = 2 - float(k);
        const y = tip[1] - 12 + float(k) * 4 + run * steep * 0.5;
        const x = tip[0] + 30 - run * 3.4;
        c.line(x, y, x + 5, y - steep * 0.8, &.{if (k % 2 == 0) .snow else .sand});
    };
    for ([2]usize{ lash_at + 2, stab_at + 1 }, 0..) |hit, k| if (since(t, hit)) |age| {
        const spot = [2]f64{ mob - 14 + 4 * float(k), ground - 9 };
        kit.burst(layer, spot, age, 4 + k, 12, if (k == 0) &melt else &cool);
        kit.lay(c, layer, if (k == 0) .red else .navy, ground + 1);
        if (k == 0) kit.sparks(c, spot, age, 9, .{ .n = 9, .aim = -110, .fan = 70, .speed = 5 });
        if (k == 1) shards(c, layer, spot, 3, age, 7);
    };
    const age = since(t, tap_at) orelse return;
    const heart = [2]f64{ mob, ground - 14 };
    if (age < 2) {
        form_fx.ragged(layer, heart[0], heart[1], 19, 3, .sky, 5, 1);
        form_fx.ragged(layer, heart[0], heart[1], 16, 4, .snow, 8, 1);
        // the cracks run out of the spot he tapped
        const tapped = [2]f64{ heart[0] - 19, heart[1] + 5 };
        for ([_][3]f64{
            .{ -52, 15, -20 }, .{ -20, 24, 14 }, .{ 12, 19, -26 }, .{ 44, 9, 20 },
        }) |crack| {
            const knee = kit.polar(tapped, crack[0], crack[1]);
            const end = kit.polar(knee, crack[0] + crack[2], 15);
            const twig = kit.polar(knee, crack[0] - crack[2] * 1.8, 8);
            kit.bar(layer, tapped, knee, 1.6, 1, &.{.blue});
            kit.bar(layer, knee, end, 1, 1, &.{.blue});
            kit.bar(layer, knee, twig, 1, 1, &.{.sky});
        }
        kit.lay(c, layer, .navy, ground + 2);
    }
    shards(c, layer, heart, 16, age, 26);
}

// splinters of the wall: long triangles that keep its curve, turn, catch the light, lie and go
fn shards(c: Canvas, layer: Canvas, heart: [2]f64, wall: f64, age: usize, n: usize) void {
    for (0..n) |k| {
        const aim = 360 * float(k) / float(n) + 14 * kit.noise(k, 2);
        const speed = 1.3 + 2.4 * kit.noise(k, 6);
        const start = kit.polar(heart, aim, wall);
        const out = kit.polar(.{ 0, 0 }, aim, speed);
        const live = float(age);
        const x = start[0] + out[0] * 7 * (1 - std.math.pow(f64, 0.87, live));
        const drop = start[1] + out[1] * live - 1.1 * live + 0.17 * live * live;
        const floor = ground + 1 + 2 * kit.noise(k, 8);
        const lies = drop >= floor;
        const y = @min(drop, floor);
        const lain: f64 = if (lies) live - 10 else 0;
        if (lain > 10 + 8 * kit.noise(k, 1)) continue;
        const spin = aim + 90 + (if (lies) 0 else live * 26 * (kit.noise(k, 4) - 0.3));
        const long = (3 + 6 * kit.noise(k, 5)) * @as(f64, if (lies) 0.6 else 1);
        const a = kit.polar(.{ x, y }, if (lies) 4 else spin, long / 2);
        const b = kit.polar(.{ x, y }, if (lies) 184 else spin + 180, long / 2);
        const glint = (age + k * 3) % 7 < 2;
        const tones: []const kit.Color = if (glint) &.{.snow} else &.{ .sky, .blue };
        kit.bar(layer, a, b, if (lies) 1 else 3.4, 0.8, tones);
    }
    kit.lay(c, layer, .navy, 62);
}
