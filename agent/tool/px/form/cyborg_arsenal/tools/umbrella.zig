//! the umbrella: shut a rapier, open a shield and a saw; the wind lifts him, it shuts

const std = @import("std");
const ease = @import("engine:ease.zig");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const kit = @import("kit.zig");

const float = kit.float;
const since = kit.since;
const ground = kit.ground;

const move = "tl_umbrella";
const keys = [_]kit.Key{
    .{ .move = "idle", .hold = 6 },
    .{ .move = move, .frame = 0, .hold = 15 },
    .{ .move = move, .frame = 1, .hold = 5, .go = -3, .out = .cubic },
    .{ .move = move, .frame = 2, .hold = 8, .go = 20, .out = .quart },
    .{ .move = move, .frame = 3, .hold = 14, .go = -1, .out = .cubic },
    .{ .move = move, .frame = 4, .hold = 13, .go = 16, .out = .cubic },
    .{ .move = move, .frame = 5, .hold = 6 },
    .{ .move = move, .frame = 6, .hold = 9, .go = 8 },
    .{ .move = move, .frame = 7, .hold = 9, .go = 12 },
    .{ .move = move, .frame = 6, .hold = 7, .go = 9 },
    .{ .move = move, .frame = 8, .hold = 4, .go = 2 },
    .{ .move = move, .frame = 9, .hold = 14 },
} ++ cyborg_ideas.stand("idle", 2);

fn at_key(index: usize) usize {
    return cyborg_ideas.start_of(&keys, index);
}

const shown_at = at_key(1);
const lunge_at = at_key(3);
const guard_at = at_key(4);
const saw_at = at_key(5);
const crouch_at = at_key(6);
const rise_at = at_key(7);
const drop_at = at_key(10);
const land_at = at_key(11);
const stand_at = at_key(12);
const near = 90;
const far = 143;
const shot_at = guard_at + 7;
const spans = [_]kit.Color{ .snow, .peach, .pink, .purple, .wine };

pub fn draw(cast: kit.Cast, out: []Canvas) !void {
    const poses = cyborg_ideas.plan(38, &keys);
    const layer = try kit.fresh(cast);
    for (out, 0..) |c, t| {
        const pose = poses[t];
        const lift = height(t);
        const hand = kit.hand_of(cast, pose, .{ .lift = lift });
        try crabs(c, cast, t);
        if (t >= land_at) effects(c, layer, poses, t);
        if (t >= rise_at and t < drop_at) wind(c, pose.x, lift, t - rise_at);
        if (t < drop_at or t >= land_at) kit.figure(c, cast, pose, .{ .lift = lift });
        if (t >= shown_at and t < stand_at) {
            const held = hold(t, hand);
            if (since(t, lunge_at + 1)) |age| if (age < 5) stab(c, layer, held.at, age);
            umbrella(layer, held);
            kit.lay(c, layer, .ink, ground + 2);
        }
        if (t >= drop_at and t < land_at) {
            fall(c, layer, pose.x, lift, t - drop_at);
            kit.figure(c, cast, pose, .{ .lift = lift });
        }
        if (t < land_at) effects(c, layer, poses, t);
    }
}

fn height(t: usize) f64 {
    if (t < rise_at or t >= land_at) return 0;
    const top = 19;
    if (t < drop_at) {
        const u = float(t - rise_at + 1) / float(drop_at - rise_at);
        const sway = @sin(u * 9) * 1.2;
        return @round(top * ease.out(.cubic, u * 1.3) + sway * @min(1, u * 3));
    }
    const u = float(t - drop_at + 1) / 4;
    return @round(top * (1 - u * u));
}

fn crabs(c: Canvas, cast: kit.Cast, t: usize) !void {
    var x: f64 = near;
    var mob: kit.Mob = .{};
    if (since(t, lunge_at + 1)) |age| {
        x += 4 * ease.out(.cubic, float(age) / 6);
        if (age < 9) mob = .{ .hurt = age / 3, .flash = age < 2 };
    }
    if (since(t, saw_at + 3)) |age| if (age < 12) {
        mob = .{ .hurt = age / 2 % 2, .flash = age % 5 == 0 };
        x += float(age % 2);
    };
    if (since(t, saw_at + 3)) |age| x += 8 * ease.out(.cubic, float(age) / 12);
    if (since(t, land_at)) |age| {
        x += 1.4 * float(@min(age, 14));
        const up = kit.toss(float(age), 2.6, 0.4);
        mob = .{ .lift = up, .hurt = if (up > 0) 1 else null, .flash = age < 2, .flip = true };
    }
    const second = far + if (since(t, land_at + 1)) |age|
        20 * ease.out(.cubic, float(age) / 14)
    else
        0;
    const spat = if (since(t, shot_at - 9)) |age| age < 5 else false;
    const landed = since(t, land_at + 1);
    try kit.crab(c, cast, t, second - @as(f64, if (spat) 2 else 0), .{
        .hurt = pick: {
            if (landed) |age| break :pick if (age < 12) age / 4 else null;
            if (spat) break :pick 0;
            break :pick null;
        },
        .flash = if (landed) |age| age < 2 else false,
        .lift = if (landed) |age| kit.toss(float(age), 2, 0.4) else 0,
    });
    try kit.crab(c, cast, t, x, mob);
}

const Hold = struct {
    at: [2]f64,
    aim: f64,
    open: f64,
    turn: f64 = 0,
    saw: bool = false,
    grown: f64 = 1,
};

fn hold(t: usize, hand: [2]f64) Hold {
    if (t < lunge_at - 5) {
        const age = float(t - shown_at);
        const flicked = @max(0, @sin((age - 6) / 7 * std.math.pi));
        const open = if (age > 5 and age < 13) @min(1, flicked * 1.6) else 0;
        const grown = @min(1, (age + 1) / 5);
        return .{ .at = hand, .aim = -58, .open = open, .turn = age * 0.1, .grown = grown };
    }
    if (t < lunge_at) return .{ .at = hand, .aim = -6, .open = 0 };
    if (t < guard_at) return .{ .at = hand, .aim = 0, .open = 0 };
    if (t < crouch_at) {
        const u = @min(1, float(t - guard_at + 1) / 3);
        const over: f64 = if (t == guard_at + 3) 0.12 else 0;
        const turning = float(t -| (saw_at - 5));
        return .{
            .at = hand,
            .aim = if (t < saw_at) -10 else 0,
            .open = u + over,
            .turn = turning * turning * 0.06,
            .saw = t >= saw_at,
        };
    }
    if (t < rise_at) return .{ .at = hand, .aim = -80, .open = 1 - float(t - crouch_at) / 6 };
    if (t < drop_at) {
        const age = float(t - rise_at);
        const open = @min(1, (age + 1) / 3) - @max(0, age - 23) * 0.4;
        return .{ .at = hand, .aim = -90 + 9 * @sin(age * 0.33), .open = open, .turn = age * 0.07 };
    }
    if (t < land_at) return .{ .at = .{ hand[0], hand[1] - 4 }, .aim = 90, .open = 0 };
    const age = float(t - land_at);
    const at = [2]f64{ hand[0] + 5, hand[1] - 5 };
    return .{ .at = at, .aim = 78, .open = 0, .grown = 1 - @max(0, age - 9) / 5 };
}

// ribs and spans of light over a steel shaft; `open` 0 a rapier, 1 a dome of 26 px
fn umbrella(c: Canvas, how: Hold) void {
    const wide = 1.8 + 11.4 * how.open;
    const deep = 13 - 6 * how.open;
    const long = (18 - 4 * how.open) * how.grown;
    const a = std.math.degreesToRadians(how.aim);
    const ux = @cos(a);
    const uy = @sin(a);
    const put = struct {
        fn put(canvas: Canvas, at: [2]f64, x: f64, y: f64, u: f64, v: f64, color: kit.Color) void {
            canvas.put(at[0] + x * u - y * v, at[1] + y * u + x * v, color);
        }
    }.put;
    var u: f64 = -4;
    while (u < long + 5 * how.grown) : (u += 0.5) {
        const steel: kit.Color = pick: {
            if (u < 0) break :pick .sand;
            if (u > long + 2) break :pick .snow;
            break :pick .sky;
        };
        put(c, how.at, ux, uy, u, 0, steel);
    }
    c.put(how.at[0] - ux * 4 - uy, how.at[1] - uy * 4 + ux, .sand);
    if (how.grown < 0.6) return;
    var v = -wide;
    while (v <= wide) : (v += 0.5) {
        const across = v / wide;
        const round = std.math.asin(across) + how.turn;
        const panel = @mod(round / std.math.pi * 5, 1);
        const top = long - deep * (1 - @sqrt(@max(0, 1 - across * across)) * how.open -
            (1 - how.open) * (1 - @abs(across)));
        const low = long - deep - 1 + 2.4 * @sin(panel * std.math.pi) * how.open;
        const odd = @mod(@floor(round / std.math.pi * 5), 2) == 0;
        u = low;
        while (u <= top) : (u += 0.5) {
            const lit = v * @as(f64, if (ux > 0.3) 1 else -1) < 0.2 * wide;
            const tone: kit.Color = pick: {
                if (panel < 0.17) break :pick .navy;
                if (u > top - 1.4) break :pick .snow;
                if (odd) break :pick (if (lit) .peach else .pink);
                if (lit) break :pick .pink;
                break :pick .purple;
            };
            put(c, how.at, ux, uy, u, v, tone);
        }
        if (panel < 0.17 and how.open > 0.5) {
            put(c, how.at, ux, uy, low - 1, v, .snow);
            put(c, how.at, ux, uy, low - 2, v * 1.05, .snow);
        }
    }
    if (!how.saw) return;
    for (0..2) |side| {
        const way: f64 = if (side == 0) -1 else 1;
        const kick = @mod(how.turn * 2, 2);
        for (0..5) |k| {
            const d = float(k);
            const slope = (wide + 1 + d * (0.5 + kick * 0.3)) * way;
            put(c, how.at, ux, uy, long - deep + 2 - d * 1.5 * way, slope, .snow);
            put(c, how.at, ux, uy, long - deep + 1 - d * 1.5 * way, slope, .pink);
        }
    }
}

// the lunge: a needle of light, whole, darker, torn
fn stab(c: Canvas, layer: Canvas, at: [2]f64, age: usize) void {
    const tip = [2]f64{ at[0] + 30 - float(age), at[1] };
    const tail = [2]f64{ at[0] - 22 + 11 * float(age), at[1] };
    const wide = 9 - 1.8 * float(age);
    kit.bar(layer, tail, .{ tip[0] - 9, tip[1] }, 0.6, wide, &.{spans[1 + @min(2, age / 2)]});
    kit.bar(layer, .{ tip[0] - 9, tip[1] }, tip, wide, 0.6, &.{spans[@min(2, age / 2)]});
    kit.bar(layer, .{ tail[0] + 12, tail[1] }, tip, 0.6, wide * 0.4, &.{.snow});
    if (age > 1) kit.tear(layer, 0.2 * float(age - 1), age);
    kit.lay(c, layer, if (age < 3) .purple else .wine, 63);
}

// the gust under him: hooked lines that rise, bent grass and leaves
fn wind(c: Canvas, x: f64, lift: f64, age: usize) void {
    for (0..5) |k| {
        const start = k * 4;
        const now = float(since(age, start) orelse continue);
        if (now > 12) continue;
        const way: f64 = if (k % 2 == 0) 1 else -1;
        const base = [2]f64{ x + way * (5 + float(k) * 2), ground - now * 2.4 };
        const long = 12 * (1 - now / 14);
        var d: f64 = 0;
        while (d < long) : (d += 0.5) {
            const curl = @max(0, long * 0.5 - d) / 3;
            const px = base[0] + way * (@sin(d * 0.3 + now * 0.2) * 1.4 + curl * curl * 0.5);
            c.put(px, base[1] + d, if (d < long * 0.45) .snow else .sky);
        }
    }
    for (0..7) |k| {
        const now = float((age + k * 4) % 14);
        if (age < k * 2) continue;
        const side = (kit.noise(k, 3) - 0.5) * 34;
        const px = x + side + @sin(now * 0.6 + float(k)) * 3;
        const py = ground - now * (1 + lift / 18) * (1 + kit.noise(k, 9));
        const flat = (age / 2 + k) % 2 == 0;
        c.put(px, py + 1, .ink);
        c.put(px + 1, py, .lime);
        c.put(px, py, .lime);
        c.put(if (flat) px - 1 else px + 1, if (flat) py else py - 1, .lime);
    }
    for (0..9) |k| {
        const off = (float(k) - 4) * 4;
        const lean = std.math.sign(off) * (2 + float((age + k) % 3));
        c.line(x + off, ground + 2, x + off + lean, ground + 1, &.{.lime});
    }
}

fn fall(c: Canvas, layer: Canvas, x: f64, lift: f64, age: usize) void {
    const foot = [2]f64{ x + 2, ground - lift + 1 };
    const long = 12 + 9 * float(age);
    const top = [2]f64{ foot[0], @max(0, foot[1] - long - 8) };
    const waist = [2]f64{ foot[0], foot[1] - 7 };
    kit.bar(layer, top, waist, 1, 15, &.{ .pink, .peach, .purple });
    kit.bar(layer, waist, .{ foot[0], foot[1] + 7 }, 13, 0.6, &.{ .snow, .peach });
    if (age > 1) kit.tear(layer, 0.18, age);
    kit.lay(c, layer, .purple, ground + 2);
}

fn effects(c: Canvas, layer: Canvas, poses: [cyborg_ideas.frames]kit.Pose, t: usize) void {
    if (since(t, lunge_at + 1)) |age| {
        kit.burst(layer, .{ near - 6, ground - 11 }, age, 6, 12, spans[0..4]);
        kit.lay(c, layer, .purple, 63);
    }
    const dome = [2]f64{ poses[shot_at].x + 24, ground - 12 };
    if (since(t, shot_at - 7)) |age| if (age < 7) {
        const x = far - 10 - (far - 14 - dome[0]) * float(age + 1) / 7;
        const y = dome[1] - 14 * @sin(float(age + 1) / 7 * std.math.pi);
        c.line(x + 3, y, x + 9 - float(age % 2), y, &.{ .navy, .blue, .navy });
        layer.disc(x, y, 2.4, .blue, 1);
        layer.disc(x - 0.6, y - 0.6, 1.2, .snow, 1);
        kit.lay(c, layer, .ink, 63);
    };
    // the shot runs off the dome as sparks, up and down along the spans
    if (since(t, shot_at)) |age| {
        kit.burst(layer, dome, age, 3, 9, &.{ .snow, .sky, .blue, .navy });
        kit.lay(c, layer, .navy, 63);
        const cold: []const kit.Color = &.{ .snow, .sky, .pink, .purple };
        kit.sparks(c, .{ dome[0], dome[1] - 6 }, age, 8, .{
            .n = 7,
            .aim = -112,
            .fan = 24,
            .speed = 6,
            .life = 12,
            .colors = cold,
        });
        kit.sparks(c, .{ dome[0], dome[1] + 5 }, age, 9, .{
            .n = 4,
            .aim = 130,
            .fan = 20,
            .speed = 4,
            .colors = cold,
        });
    }
    for (0..9) |back| {
        const born = t -| back;
        if (born < saw_at + 3 or born >= crouch_at) continue;
        const x = poses[born].x + 25;
        for ([2]f64{ -132, 128 }, [2]f64{ -10, 6 }) |aim, off| kit.sparks(
            c,
            .{ x, ground - 10 + off },
            back,
            born * 2,
            .{ .n = 3, .aim = aim, .fan = 22, .speed = 6, .colors = spans[0..4] },
        );
    }
    const age = since(t, land_at) orelse return;
    const x = poses[land_at].x + 5;
    if (age < 12) petals(layer, x, age);
    kit.lay(c, layer, if (age < 5) .purple else .wine, ground + 3);
    kit.clods(c, .{ x, ground }, age, 12, .{ .n = 9, .up = 3, .out = 2.4, .grass = true });
    for (0..4) |k| {
        const way: f64 = if (k % 2 == 0) 1 else -1;
        const slide = way * (8 + 16 * ease.out(.cubic, float(age) / 16) + 3 * float(k / 2));
        kit.puff(c, x + slide, ground - 2, 3.2, age + k, 20, k);
    }
}

// its spans of light blown off the ribs: eight leaves that open flat like a flower and tear
fn petals(c: Canvas, x: f64, age: usize) void {
    const u = ease.out(.cubic, float(age + 2) / 8);
    for (0..7) |k| {
        const aim = -180 + float(k) * 30;
        const long = (if (k % 2 == 0) @as(f64, 25) else 17) * u;
        const root = kit.polar(.{ x, ground - 1 }, aim, if (age < 3) 2 else long * 0.35);
        const end = kit.polar(.{ x, ground - 1 }, aim + 4, long + 2);
        const waist = kit.mix(root, end, 0.6);
        const wide = 8 * (1 - float(age) / 13);
        const tone = spans[@min(3, 1 + age / 3 + k % 2)];
        kit.bar(c, root, waist, 1, wide, &.{ spans[@min(3, age / 3)], tone });
        kit.bar(c, waist, end, wide, 0.6, &.{ spans[@min(3, age / 3)], tone });
    }
    if (age < 3) kit.bar(c, .{ x, ground }, .{ x, ground - 34 + 6 * float(age) }, 9, 1, &.{.snow});
    if (age > 4) kit.tear(c, float(age - 4) * 0.11, 3);
}
