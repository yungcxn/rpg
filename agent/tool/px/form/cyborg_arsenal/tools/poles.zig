//! the poles: a magnet for a hand; one crab made red, one blue, they clang together, then it flips

const std = @import("std");
const ease = @import("engine:ease.zig");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const kit = @import("kit.zig");

const float = kit.float;
const since = kit.since;
const ground = kit.ground;

const move = "tl_poles";
const middle = 88;
const keys = [_]kit.Key{
    .{ .move = "idle", .hold = 6 },
    .{ .move = move, .frame = 0, .hold = 15 },
    .{ .move = move, .frame = 1, .hold = 5, .go = -3, .out = .cubic },
    .{ .move = move, .frame = 2, .hold = 9, .go = 14, .out = .quart },
    .{ .move = move, .frame = 1, .hold = 6, .go = -11, .out = .cubic },
    .{ .move = move, .frame = 2, .hold = 9, .go = -14, .out = .quart },
    .{ .move = move, .frame = 3, .hold = 9, .go = 14, .out = .cubic },
    .{ .move = move, .frame = 4, .hold = 15 },
    .{ .move = move, .frame = 5, .hold = 3 },
    .{ .move = move, .frame = 6, .hold = 17 },
    .{ .move = move, .frame = 7, .hold = 14 },
} ++ cyborg_ideas.stand("idle", 2);

fn at_key(index: usize) usize {
    return cyborg_ideas.start_of(&keys, index);
}

const shown_at = at_key(1);
const red_at = at_key(3) + 2;
const turn_at = at_key(4);
const blue_at = at_key(5) + 2;
const cross_at = at_key(6);
const jump_at = at_key(7);
const meet_at = jump_at + 5;
const pound_at = at_key(8);
const beat_at = at_key(9);
const flip_at = at_key(10);
const reds = [_]kit.Color{ .snow, .peach, .red, .wine };
const blues = [_]kit.Color{ .snow, .sky, .blue, .navy };
const perch = 13;

pub fn draw(cast: kit.Cast, out: []Canvas) !void {
    const poses = cyborg_ideas.plan(middle, &keys);
    const layer = try kit.fresh(cast);
    for (out, 0..) |c, t| {
        const pose = poses[t];
        const right = crab_x(t, 1);
        const left = crab_x(t, -1);
        try mobs(c, cast, t, left, right);
        if (t >= cross_at + 2 and t < meet_at) {
            lines(c, .{ left + 8, ground - 9 }, .{ right - 8, ground - 9 }, t, true);
        }
        const how: kit.Stand = .{ .lift = height(t), .flip = t >= turn_at and t < cross_at };
        const held = t >= shown_at and t < flip_at + 11;
        const behind = t >= jump_at and t < pound_at;
        if (!behind) kit.figure(c, cast, pose, how);
        if (held) {
            magnet(layer, kit.hand_of(cast, pose, how), t);
            kit.lay(c, layer, .ink, 63);
        }
        if (behind) kit.figure(c, cast, pose, how);
        blows(c, layer, t, left, right);
    }
}

fn height(t: usize) f64 {
    if (t < jump_at) return 0;
    if (t < pound_at) {
        const u = float(t - jump_at + 1) / 15;
        return @round(27 * @sin(@min(1, u * 1.25) * std.math.pi / 2.0) - 3 * u);
    }
    if (t < beat_at) return perch + 11 * (1 - float(t - pound_at + 1) / 3);
    if (t < flip_at) return perch + @as(f64, if (beaten(t) < 2) 0 else 2);
    const age = float(t - flip_at);
    return @round(@max(0, perch + 2.6 * age - 0.3 * age * age));
}

// frames since the last of three blows on the pair
fn beaten(t: usize) usize {
    return if (t < beat_at) 99 else (t - beat_at) % 6;
}

fn crab_x(t: usize, way: f64) f64 {
    const hit = if (way > 0) red_at else blue_at;
    var off: f64 = 42;
    if (since(t, hit)) |age| off += 5 * ease.out(.cubic, float(age) / 6);
    if (since(t, cross_at + 3)) |age| {
        // they lean against it, then slide faster and faster
        const u = @min(1, float(age) / float(meet_at - cross_at - 3));
        off += (9 - off) * u * u * u;
        if (u >= 1) off += if (float(t) - float(meet_at) < 4) 2 - float((t - meet_at) / 2) else 0;
    }
    const other: usize = if (way > 0) 1 else 0;
    if (t >= meet_at and t < flip_at) off += float((t / 2 + other) % 2);
    if (since(t, flip_at)) |age| off += 9.5 * float(age);
    return middle + way * off;
}

fn mobs(c: Canvas, cast: kit.Cast, t: usize, left: f64, right: f64) !void {
    for ([2]f64{ left, right }, 0..) |x, k| {
        const red = k == 1;
        const hit: usize = if (red) red_at else blue_at;
        const pulled = t >= cross_at + 3 and t < meet_at;
        var mob: kit.Mob = .{ .flip = red };
        if (since(t, hit)) |age| if (age < 8) {
            mob.hurt = age / 3;
            mob.flash = age < 2;
        };
        if (pulled) mob.hurt = 0;
        if (t >= meet_at) {
            mob.hurt = t / 3 % 2;
            mob.flash = t < meet_at + 2 or beaten(t) < 2 and t < flip_at;
        }
        if (since(t, flip_at)) |age| mob.lift = kit.toss(float(age), 2.4, 0.2);
        if (x < -20 or x > 200) continue;
        try kit.crab(c, cast, t, x, mob);
        if (t < hit) continue;
        const ramp: []const kit.Color = if (red) &reds else &blues;
        charge(c, x, ground - mob.lift - 8, t, ramp, red);
        // scratched furrows of the feet it digs in
        if (pulled) for (0..3) |n| {
            const foot = x + (float(n) - 1) * 6;
            const back: f64 = if (red) 9 else -9;
            c.line(foot, ground + 1, foot + back, ground + 1, &.{.wine});
        };
    }
}

// its pole: the shell's rim lit, the sign cut into it, sparks that cling and jump round it
fn charge(c: Canvas, x: f64, y: f64, t: usize, ramp: []const kit.Color, plus: bool) void {
    const pulse: usize = if (t / 4 % 2 == 0) 0 else 1;
    for (0..4) |k| {
        const step = t / 3 + k * 2;
        const a = float(step) * 0.8 + float(k) * 1.6;
        const from = [2]f64{ x + @cos(a) * 11, y + @sin(a) * 7 };
        const kink = [2]f64{ from[0] + @cos(a + 1.9) * 3, from[1] + @sin(a + 1.9) * 3 };
        const end = [2]f64{ kink[0] + @cos(a + 0.6) * 3, kink[1] + @sin(a + 0.6) * 3 };
        c.line(from[0], from[1], kink[0], kink[1], &.{ramp[1]});
        c.line(kink[0], kink[1], end[0], end[1], &.{ramp[2]});
    }
    for (0..7) |k| {
        const d = float(k) - 3;
        for ([3]f64{ -1, 0, 1 }) |e| {
            c.put(x + d, y + e, ramp[3]);
            if (plus) c.put(x + e, y + d, ramp[3]);
        }
    }
    for (0..5) |k| {
        const d = float(k) - 2;
        c.put(x + d, y, ramp[pulse]);
        if (plus) c.put(x, y + d, ramp[pulse]);
    }
}

// lines of the field: they bow, light runs along them to the middle; torn outward once it flips
fn lines(c: Canvas, a: [2]f64, b: [2]f64, t: usize, pull: bool) void {
    for (0..5) |k| {
        const bow = (float(k) - 2) * 13;
        const via = [2]f64{ (a[0] + b[0]) / 2, a[1] + bow - @as(f64, if (k == 2) 0 else 2) };
        var u: f64 = 0;
        while (u <= 1) : (u += 0.006) {
            const p = kit.bend(a, via, b, u);
            const near = if (u < 0.5) u else 1 - u;
            const run = @mod(near * 6 - float(t) * @as(f64, if (pull) 0.22 else -0.22), 1);
            if (run > 0.5 or p[1] > ground) continue;
            const ramp: []const kit.Color = if (u < 0.5) &blues else &reds;
            c.put(p[0], p[1], if (run < 0.12) .snow else ramp[if (run < 0.3) 1 else 2]);
        }
    }
}

// a horseshoe out of his wrist: steel, a red horn and a blue one with bright ends
fn magnet(c: Canvas, hand: [2]f64, t: usize) void {
    const age = float(t - shown_at);
    const back = if (since(t, flip_at + 5)) |gone| 1 - float(gone + 1) / 6 else 1;
    const grown = @min(back, (age + 1) / 6);
    const open = @min(back, @max(0, (age - 4) / 5)) + @as(f64, if (age == 10) 0.25 else 0);
    const twisted = t >= turn_at and t < flip_at;
    var aim: f64 = pick: {
        if (t < red_at - 7) break :pick -30;
        if (t < red_at - 2) break :pick -8;
        break :pick 0;
    };
    if (t >= turn_at) aim = if (t < blue_at - 2) 160 else 180;
    if (t >= cross_at) aim = pick: {
        if (t < jump_at) break :pick -60;
        if (t < pound_at) break :pick -90;
        break :pick 90;
    };
    if (t >= flip_at) aim = 90 + 180 * @min(1, float(t - flip_at) / 4);
    for ([2]f64{ -1, 1 }) |side| {
        const red = (side < 0) != twisted;
        const root = kit.polar(hand, aim, 1);
        const elbow = kit.polar(kit.polar(hand, aim, 2 + grown), aim + 90 * side, 1 + 4 * open);
        const horn = kit.polar(elbow, aim, 6 * grown);
        const tip = kit.polar(elbow, aim, 9 * grown);
        const ramp: []const kit.Color = if (red) &reds else &blues;
        kit.bar(c, root, elbow, 3, 3, &.{ .sky, .purple });
        kit.bar(c, elbow, horn, 3, 3, &.{ ramp[1], ramp[2], ramp[2] });
        kit.bar(c, horn, tip, 3, 3, &.{ .snow, ramp[1] });
    }
    // the gap crackles
    if (open < 0.9 or t / 2 % 3 == 0) return;
    const gap = kit.polar(hand, aim, 11);
    for (0..9) |k| {
        const off = float(k) - 4;
        const wob = (kit.noise(k + t, 5) - 0.5) * 4;
        const p = kit.polar(kit.polar(gap, aim, wob), aim + 90, off);
        c.put(p[0], p[1], pick: {
            if (k % 3 == 1) break :pick .snow;
            if ((off < 0) != twisted) break :pick .red;
            break :pick .blue;
        });
    }
}

fn blows(c: Canvas, layer: Canvas, t: usize, left: f64, right: f64) void {
    if (since(t, shown_at + 9)) |age| kit.click(c, .{ middle + 14, ground - 14 }, age, .snow);
    for ([2]usize{ red_at, blue_at }, [2]f64{ 1, -1 }, 0..) |hit, way, k| {
        const ramp: []const kit.Color = if (k == 0) &reds else &blues;
        const spot = [2]f64{ middle + way * 33, ground - 9 };
        if (since(t, hit)) |age| {
            // a slap: a tall flat front, its rear torn along the way it came
            if (age < 5) for (0..13) |n| {
                const off = float(n) - 6;
                const lag = off * off * 0.14;
                const rough = kit.noise(n * 3 + age * 5, k);
                const long = (12 - lag * 2) * rough + 4 - 1.6 * float(age);
                const x = spot[0] - way * lag;
                if (long < 1) continue;
                const y = spot[1] + off * (1 + 0.1 * float(age));
                layer.set(@intFromFloat(@round(x)), @intFromFloat(@round(y)), .snow);
                const tone = ramp[@min(2, age / 2 + n % 2)];
                kit.bar(layer, .{ x, y }, .{ x - way * long, y }, 1, 1, &.{tone});
            };
            kit.lay(c, layer, ramp[3], ground + 1);
            const aim: f64 = if (way > 0) -120 else -60;
            const cold: kit.Sparks = .{ .n = 8, .aim = aim, .fan = 70, .speed = 5, .colors = ramp };
            kit.sparks(c, spot, age, 5 + k, cold);
        }
    }
    if (since(t, meet_at)) |age| {
        clang(c, layer, age, 24, 1);
        for (0..4) |k| {
            const way: f64 = if (k % 2 == 0) 1 else -1;
            const slide = way * (12 + 3 * float(k) + 8 * ease.out(.cubic, float(age) / 12));
            kit.puff(c, middle + slide, ground - 1, 3, age, 17, k);
        }
    }
    if (t >= beat_at and t < flip_at) {
        const nth = (t - beat_at) / 6;
        clang(c, layer, beaten(t), 13 + 3 * float(nth), 7 + nth);
    }
    if (since(t, flip_at)) |age| {
        clang(c, layer, age, 31, 3);
        // the field turned inside out: lines thrown after both of them
        if (age < 9) {
            const from = middle + 8 * float(age);
            lines(c, .{ from, ground - 9 }, .{ @min(right, 176) + 4, ground - 9 }, t, false);
            const other = middle - 8 * float(age);
            lines(c, .{ @max(left, 0) - 4, ground - 9 }, .{ other, ground - 9 }, t, false);
        }
        for ([2]f64{ -1, 1 }) |way| for (0..14) |k| {
            const old = float(age) - float(k) * 0.7;
            if (old < 0 or old > 22) continue;
            const x = middle + way * (8 + float(k) * 6);
            c.line(x, ground + 1, x + way * 4, ground + 1, &.{if (old < 4) .sand else .wine});
        };
        const torn: kit.Clods = .{ .n = 12, .up = 3.2, .out = 3, .grass = true };
        kit.clods(c, .{ middle, ground }, age, 33, torn);
    }
}

// red and blue struck out of each other
fn clang(c: Canvas, layer: Canvas, age: usize, size: f64, seed: usize) void {
    const spot = [2]f64{ middle, ground - 9 };
    if (age < 7) {
        for (0..8) |k| {
            const way: f64 = if (k % 2 == 0) 1 else -1;
            const aim = -90 + way * (14 + 23 * float(k / 2) + 10 * kit.noise(k, seed));
            const long = size * (0.6 + 0.5 * kit.noise(k + 3, seed)) * (0.85 + 0.05 * float(age));
            const from = if (age < 2) 0 else long * (0.3 + 0.1 * float(age));
            const ramp: []const kit.Color = if (way > 0) &reds else &blues;
            const wide = size * 0.24 * (1 - float(age) / 6);
            const root = kit.polar(spot, aim, from);
            const tip = kit.polar(spot, aim, long);
            kit.bar(layer, root, tip, @max(0.8, wide + 1.2), 0.6, &.{ramp[if (age < 4) 1 else 2]});
            if (age < 3) kit.bar(layer, root, kit.mix(root, tip, 0.7), wide, 0.5, &.{.snow});
        }
        kit.lay(c, layer, if (age < 4) .purple else .navy, ground + 1);
    }
    const both: []const kit.Color = &.{ .snow, .sand, .orange, .rust };
    const speed = size * 0.27;
    const iron: kit.Sparks = .{ .n = 9, .aim = -90, .fan = 75, .speed = speed, .colors = both };
    kit.sparks(c, spot, age, seed * 11, iron);
}
