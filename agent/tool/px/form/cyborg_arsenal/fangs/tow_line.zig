//! heavy a, the drag: a foe on a line of light, ploughed over the grass and slung into the next

const std = @import("std");
const Canvas = @import("../../Canvas.zig");
const twin_grip = @import("twin_grip.zig");
const duel = @import("duel.zig");

const Color = duel.Color;
const Key = duel.Key;
const View = duel.View;
const float = duel.float;
const since = duel.since;
const ground = duel.ground;
const start_of = twin_grip.start_of;

// the line in the field he runs on, and the foes' one: he goes past, never over
const lane = ground + 5;
const far = ground - 5;
// the field reaches further left than its strip shows: every x here is counted from the strip's own
// edge at the start
const margin = 24;

const Knot = struct {
    at: usize,
    x: f64,
    y: f64 = far,
    lift: f64 = 0,
    quarters: f64 = 0,
};

const Tow = struct {
    foe: usize,
    knots: []const Knot,
    // the fang goes in, it is torn off its legs, let go, stopped
    hook: usize,
    tears: usize,
    free: usize,
    stops: usize,
    hand: []const u8 = "fist",
    // strung on behind another one: no line of its own
    strung: bool = false,
};

fn slope(a: Knot, b: Knot, comptime name: []const u8) f64 {
    return (@field(b, name) - @field(a, name)) / float(b.at - a.at);
}

fn between(knots: []const Knot, k: usize, t: usize, comptime name: []const u8) f64 {
    const a = knots[k];
    const b = knots[k + 1];
    const here = slope(a, b, name);
    const before = if (k == 0) here else slope(knots[k - 1], a, name);
    const after = if (k + 2 == knots.len) here else slope(b, knots[k + 2], name);
    const long = float(b.at - a.at);
    const u = float(t - a.at) / long;
    // no overshoot where it stops or turns back
    const leaves = if (before * here <= 0) 0 else (before + here) / 2;
    const comes = if (after * here <= 0) 0 else (after + here) / 2;
    const v = u * u * (3 - 2 * u);
    const bent = leaves * u * (1 - u) * (1 - u) - comes * u * u * (1 - u);
    return @field(a, name) + (@field(b, name) - @field(a, name)) * v + long * bent;
}

fn at_knots(knots: []const Knot, t: usize) ?duel.Held {
    if (t < knots[0].at) return null;
    const last = knots[knots.len - 1];
    if (t >= last.at) return .{
        .x = last.x + margin,
        .y = last.y,
        .lift = last.lift,
        .quarters = last.quarters,
    };
    var k: usize = 0;
    while (t >= knots[k + 1].at) k += 1;
    return .{
        .x = @round(between(knots, k, t, "x")) + margin,
        .y = @round(between(knots, k, t, "y")),
        .lift = @round(@max(0, between(knots, k, t, "lift"))),
        .quarters = between(knots, k, t, "quarters"),
    };
}

fn towed(comptime tow: Tow) fn (usize) ?duel.Held {
    return struct {
        fn held(t: usize) ?duel.Held {
            var at = at_knots(tow.knots, t) orelse return null;
            // on its back it is shaken by the ground
            if (at.lift == 0 and t > tow.tears + 4 and t < tow.stops) {
                at.quarters += ([4]f64{ 0, 0.25, 0, -0.25 })[(t / 2) % 4];
                at.lift = if (t % 4 == 0) 1 else 0;
            }
            return at;
        }
    }.held;
}

/// the light from his hand to the fang in its flank: it hangs as it pays out, then it is tight
fn leash(v: View, tow: Tow) void {
    if (tow.strung or v.t < tow.hook or v.t >= tow.free) return;
    const look = v.look();
    const s = duel.state(v.act.foes[tow.foe], v.t);
    const from = twin_grip.hand(v.cast, v.pose, tow.hand);
    const side: f64 = if (from[0] > s.x) 1 else -1;
    const to: [2]f64 = .{ s.x + side * 5, s.y - s.lift - 6 };
    const slack: f64 = if (v.t < tow.tears) 5 else 0;
    const long = @max(1, std.math.hypot(to[0] - from[0], to[1] - from[1]));
    var d: f64 = 0;
    while (d <= long) : (d += 0.5) {
        const u = d / long;
        const x = from[0] + (to[0] - from[0]) * u;
        const y = from[1] + (to[1] - from[1]) * u + 4 * slack * u * (1 - u);
        const link = @mod(@trunc(d) + float(v.t * 3), 9);
        const bright: Color = if (link < 3) .snow else .pink;
        c_line(v.c, x, y, bright, if (link < 3) look.bands[0] else .purple);
    }
    const deg = std.math.atan2(from[1] - to[1], from[0] - to[0]) * 180 / std.math.pi;
    duel.fang(v.c, to, deg + 180, 0.7, 1, v.t < tow.hook + 3, look);
}

fn c_line(c: Canvas, x: f64, y: f64, core: Color, under: Color) void {
    c.put(x, y, core);
    c.put(x, y + 1, under);
}

/// the earth its shell opens, older the further back; what lies in it is the level's own
fn furrow(v: View, tow: Tow) void {
    const from = tow.tears + 4;
    if (v.t < from) return;
    const foe = v.act.foes[tow.foe];
    const look = v.look();
    var last = duel.state(foe, from);
    for (from + 1..@min(v.t, tow.stops) + 1) |t| {
        const s = duel.state(foe, t);
        defer last = s;
        const age = float(v.t - t);
        if (s.lift > 2 or s.x == last.x) continue;
        const way: f64 = if (s.x > last.x) 1 else -1;
        var gone: f64 = 0;
        while (gone < @abs(s.x - last.x)) : (gone += 1) {
            const x = last.x + way * (gone - 6);
            const y = @round(last.y + (s.y - last.y) * gone / @abs(s.x - last.x));
            const col: usize = @intFromFloat(@max(0, x));
            const closes = age / 38 + 0.35 * twin_grip.noise(col / 2, tow.foe);
            if (closes >= 1) continue;
            v.c.put(x, y - 1, if (closes < 0.6) .wine else .rust);
            v.c.put(x, y, if (closes < 0.75) .ink else .wine);
            if (closes < 0.8) v.c.put(x, y + 1, if (col % 5 < 3) .rust else .wine);
            if (closes < 0.5 and col % 7 == 3) {
                v.c.put(x, y - 2, .rust);
                v.c.put(x + 1, y - 2, .orange);
            }
            if (v.act.level == 1) continue;
            const glows: f64 = if (v.act.level == 2) 11 else 8;
            if (age < glows * (0.7 + 0.5 * twin_grip.noise(col, 4))) {
                v.c.put(x, y, if (age < glows * 0.4) .snow else look.bands[0]);
            }
            if (v.act.level < 3 or col % 9 != 0 or age > 12) continue;
            const up = ([_]f64{ 0.4, 0.8, 1, 1, 1, 0.95, 0.9, 0.8, 0.65, 0.5, 0.35, 0.2, 0.1 });
            twin_grip.blade(v.c, .{ x, y }, -90 + 18 * way, .{
                .len = 7 * up[@intFromFloat(age)],
                .half = &.{ 1.7, 1.1, 0.5 },
                .ramp = if (age < 6) &.{ .sand, .snow } else &.{ .orange, .sand },
            });
        }
    }
}

/// grass and clods thrown off its shell on both sides as it ploughs
fn ploughed(v: View, tow: Tow) void {
    const foe = v.act.foes[tow.foe];
    var at = tow.tears + 5;
    while (at < tow.stops) : (at += 3) {
        const age = since(v.t, at) orelse return;
        const s = duel.state(foe, at);
        const before = duel.state(foe, at - 1);
        const went = s.x - before.x;
        if (s.lift > 2 or @abs(went) < 1.5) continue;
        const way: f64 = if (went > 0) 1 else -1;
        const fast = @min(1.6, @abs(went) / 4);
        twin_grip.bits(v.c, age, .{
            .at = .{ s.x + 8 * way, s.y },
            .n = 3,
            .seed = at,
            .life = 12,
            .dir = -90 + 20 * way,
            .spread = 35,
            .far = 9 + 5 * fast,
            .fall = 0.3,
            .floor = s.y + 1,
            .ramp = &.{ .lime, .lime, .navy },
            .shape = .blade,
        });
        twin_grip.bits(v.c, age, .{
            .at = .{ s.x - 7 * way, s.y },
            .n = 3,
            .seed = at * 5,
            .life = 13,
            .dir = -90 - 35 * way,
            .spread = 30,
            .far = 10 + 6 * fast,
            .fall = 0.34,
            .floor = s.y + 1,
            .ramp = &.{ .orange, .rust, .wine },
            .shape = .clod,
        });
    }
}

/// the light its flight past him leaves on its own way: thick and white behind it, then thin
fn wake(v: View, tow: Tow) void {
    if (tow.strung) return;
    const from = tow.free - 5;
    const head = since(v.t, from) orelse return;
    const over = float(v.t -| tow.stops);
    if (over > 4 or head == 0) return;
    const look = v.look();
    const foe = v.act.foes[tow.foe];
    const newest = @min(v.t, tow.stops);
    const oldest = @max(from, v.t -| 6);
    if (newest <= oldest) return;
    const full = float(newest - oldest);
    var last = duel.state(foe, oldest);
    for (oldest + 1..newest + 1) |t| {
        const s = duel.state(foe, t);
        defer last = s;
        const long = @abs(s.x - last.x);
        const way: f64 = if (s.x > last.x) 1 else -1;
        var gone: f64 = 0;
        while (gone < long) : (gone += 1) {
            const u = gone / long;
            const x = last.x + way * gone;
            const part = (float(t - oldest) - 1 + u) / full;
            if (part < 0.22 * over) continue;
            const y = last.y + (s.y - last.y) * u - 5;
            const wide = 5.5 * part * (1 - 0.18 * over);
            var d: f64 = -wide;
            while (d <= wide) : (d += 1) {
                const col: usize = @intFromFloat(@max(0, x));
                const row: usize = @intFromFloat(@abs(d));
                if (twin_grip.noise(col / 4, row + 3) > 0.45 + part) continue;
                const shade = @abs(d) / (wide + 0.5) * 0.7 + (1 - part) * 0.5;
                const count = float(look.bands.len);
                const step: usize = @intFromFloat(@min(count - 1, shade * count));
                v.c.put(x - 9 * way, y + d * 0.8, look.bands[step]);
            }
        }
    }
}

const Clash = struct { at: usize, x: f64, y: f64 = far, size: f64, way: f64 = 1 };
const Scene = struct { tows: []const Tow, clashes: []const Clash, clap: ?Clash = null };

/// a slung one meets the next: earth out to both sides, the level's own pieces, its own shape
fn clash(v: View, hit: Clash) void {
    const age = since(v.t, hit.at) orelse return;
    const look = v.look();
    const at: [2]f64 = .{ hit.x, hit.y - 8 };
    for ([2]f64{ -9, 9 }) |go| twin_grip.dust(v.c, at[0] + go, hit.y, age, 3.4, go, hit.at);
    twin_grip.bits(v.c, age, .{
        .at = at,
        .n = 4 + 4 * v.act.level,
        .seed = hit.at,
        .life = 14 + 3 * float(v.act.level),
        .dir = -90 + 28 * hit.way,
        .spread = 62,
        .far = 18 + 5 * float(v.act.level),
        .fall = 0.26,
        .ramp = look.embers,
        .shape = look.shape,
    });
    switch (v.act.level) {
        1 => twin_grip.rays(v.c, at, age, 9, hit.size, look.embers),
        // a sickle of ice laid open through both, from the grass up
        2 => if (age < duel.eaten.len) twin_grip.sweep(v.c, .{
            .at = .{ at[0] - 6 * hit.way, at[1] - 3 },
            .rx = hit.size * 3.4,
            .ry = hit.size * 2.2,
            .tilt = -14 * hit.way,
            .a0 = if (hit.way > 0) 118 else 62,
            .a1 = if (hit.way > 0) -48 else 228,
            .thick = hit.size * (1.1 - 0.12 * float(age)),
            .eat = duel.eaten[age],
            .bands = if (age < 3) look.bands else look.dying,
        }),
        else => {},
    }
}

fn drawn(comptime scene: Scene, comptime side: twin_grip.Side) fn (View) void {
    return struct {
        fn draw(v: View) void {
            if (side == .back) {
                for (scene.tows) |tow| furrow(v, tow);
                return;
            }
            for (scene.tows) |tow| {
                const near = tow.knots[0].y > v.pose.y;
                if (near == (side == .front)) {
                    wake(v, tow);
                    leash(v, tow);
                }
                if (side == .front) ploughed(v, tow);
            }
            if (side != .front) return;
            for (scene.clashes) |hit| clash(v, hit);
            const clap = scene.clap orelse return;
            if (since(v.t, clap.at)) |age| for ([2]f64{ 1, -1 }) |way| {
                duel.jaws(v.c, .{ clap.x, clap.y - 9 }, way, age, .{
                    .size = clap.size,
                    .teeth = 4,
                    .open = 0.36,
                }, v.look());
            };
        }
    }.draw;
}

const Paint = struct { runs: []const [2]usize, hauls: []const [2]usize };
fn moved(comptime how: Paint) fn (*[132]duel.Pose) void {
    return struct {
        fn paint(poses: *[132]duel.Pose) void {
            for (how.runs) |run| for (poses[run[0]..run[1]], 0..) |*pose, age| {
                pose.frame = @intCast(age % 8);
            };
            // the hand goes with it: behind him, the far side, ahead
            for (how.hauls) |haul| for (poses[haul[0]..haul[1]], 0..) |*pose, age| {
                pose.frame = @intCast((4 + age * 5 / (haul[1] - haul[0])) % 8);
            };
        }
    }.paint;
}

const tap_keys = [_]Key{
    .{ .move = "idle", .hold = 5 },
    .{ .move = "fg_set", .hold = 5 },
    .{ .move = "fg_hunt", .hold = 1 },
    .{ .move = "fg_hunt", .frame = 1, .hold = 3, .x = 9, .y = ground + 3 },
    .{ .move = "fg_hunt", .frame = 2, .hold = 4, .x = 8, .y = lane },
    .{ .move = "fg_fly", .hold = 2, .x = 20, .lift = 3 },
    .{ .move = "fg_fly", .frame = 1, .hold = 3, .x = 44, .lift = 1, .bare = .right },
    .{ .move = "fg_run", .hold = 5, .x = 60, .lift = 0, .bare = .right },
    .{ .move = "fg_set", .frame = 2, .hold = 3, .x = 64, .out = .cubic, .bare = .right },
    .{ .move = "fg_sway", .hold = 6, .x = 64, .bare = .right },
    .{ .move = "fg_hunt", .frame = 5, .hold = 7, .x = 67, .out = .cubic },
    .{ .move = "fg_set", .frame = 5, .hold = 7, .x = 62 },
    .{ .move = "fg_hunt", .hold = 1 },
    .{ .move = "fg_hunt", .frame = 1, .hold = 3, .x = 61 },
    .{ .move = "fg_hunt", .frame = 2, .hold = 4, .x = 59 },
    .{ .move = "fg_fly", .hold = 2, .x = 72, .lift = 3 },
    .{ .move = "fg_fly", .frame = 1, .hold = 4, .x = 108, .lift = 1, .bare = .right },
};
const tap = start_of(&tap_keys, 6);
const tap_haul = start_of(&tap_keys, 9);
const tap_free = start_of(&tap_keys, 10) - 1;
const tap_hits = tap_free + 2;
const held = start_of(&tap_keys, 16);
const runs = start_of(&tap_keys, 17);

const tapped: Tow = .{
    .foe = 0,
    .hook = tap,
    .tears = tap + 3,
    .free = tap_free,
    .stops = tap_hits,
    .knots = &.{
        .{ .at = tap + 3, .x = 28 },
        .{ .at = tap + 5, .x = 30, .lift = 6, .quarters = 0.9 },
        .{ .at = tap + 7, .x = 35, .quarters = 2 },
        .{ .at = tap_haul, .x = 42, .quarters = 2 },
        .{ .at = tap_haul + 3, .x = 53, .quarters = 2 },
        .{ .at = tap_free, .x = 68, .quarters = 2 },
        .{ .at = tap_hits, .x = 80, .quarters = 2 },
    },
};
const dragged: duel.Foe = .{
    .x = 28 + margin,
    .y = far,
    .held = towed(tapped),
    .hits = &.{
        .{ .at = tapped.hook, .push = 0, .big = 2, .deg = 6 },
        .{ .at = tap_hits, .push = 0, .deg = -20, .quiet = true },
    },
    .dies = tap_hits + 1,
    .whole = true,
    .fling = .{ 4, -7 },
    .fling_low = .{ 3, -6 },
};
const tap_clash: Clash = .{ .at = tap_hits, .x = 86 + margin, .size = 5 };

// held he turns where he likes: what hangs on the line swings out wide and comes after him
fn round_keys(comptime bare: twin_grip.Bare) [tap_keys.len + 9]Key {
    var keys = tap_keys ++ [_]Key{
        .{ .move = "fg_run", .hold = 7, .x = 140, .lift = 0, .bare = .right },
        .{ .move = "fg_set", .frame = 2, .hold = 4, .x = 146, .out = .cubic, .bare = .right },
        .{ .move = "fg_run", .hold = 6, .x = 124, .bare = bare, .flip = true },
        .{ .move = "fg_run", .hold = 8, .x = 84, .bare = bare, .flip = true },
        .{
            .move = "fg_set",
            .frame = 2,
            .hold = 4,
            .x = 79,
            .out = .cubic,
            .bare = bare,
            .flip = true,
        },
        .{ .move = "fg_sway", .hold = 6, .x = 80, .bare = bare, .flip = true },
        .{
            .move = if (bare == .both) "fg_bite" else "fg_hunt",
            .frame = if (bare == .both) 1 else 5,
            .hold = 11,
            .x = 77,
            .out = .cubic,
            .flip = true,
        },
        .{ .move = "fg_set", .frame = 5, .hold = 8, .x = 92, .y = ground, .flip = true },
        .{ .move = "idle", .hold = 60, .flip = true },
    };
    for (&keys) |*key| key.x = (key.x orelse continue) + margin;
    return keys;
}

/// a fresh one comes in from the left while he is on his way back
fn walks_in(t: usize) ?duel.Held {
    const from = runs + 14;
    if (t >= from + 24) return null;
    const gone = @max(-20, float(t) - float(from));
    return .{ .x = @round(margin - 14 + 1.9 * gone), .y = far, .runs = true };
}

fn round(comptime level: usize) duel.Act {
    const pair = level == 3;
    const keys = round_keys(if (pair) .both else .right);
    const back = runs + 11;
    const haul = start_of(&keys, 22);
    const free = start_of(&keys, 23) - 1;
    const hits = free + 2;
    // two in tow keep a line of the field each
    const turns: f64 = if (pair) far - 3 else far;
    const swings: f64 = if (pair) far - 4 else far + 3;
    const comes_back: f64 = if (pair) far - 3 else ground;
    const tow: Tow = .{
        .foe = 1,
        .hook = held,
        .tears = held + 4,
        .free = free,
        .stops = hits,
        .knots = &.{
            .{ .at = held + 4, .x = 94 },
            .{ .at = held + 6, .x = 95, .lift = 6, .quarters = 0.9 },
            .{ .at = held + 8, .x = 100, .quarters = 2 },
            .{ .at = back, .x = if (pair) 116 else 120, .quarters = 2 },
            .{ .at = back + 5, .x = if (pair) 134 else 146, .y = turns, .quarters = 2.2 },
            .{ .at = back + 7, .x = if (pair) 137 else 152, .y = swings, .quarters = 2.6 },
            .{ .at = back + 9, .x = if (pair) 134 else 144, .y = comes_back, .quarters = 3 },
            .{ .at = back + 12, .x = 124, .y = comes_back, .quarters = 3 },
            .{ .at = haul - 3, .x = 113, .y = if (pair) far - 3 else ground - 1, .quarters = 2 },
            .{ .at = haul, .x = 105, .y = far - 1, .quarters = 2 },
            .{ .at = haul + 3, .x = 92, .y = far - 1, .quarters = 2 },
            .{ .at = free, .x = 74, .y = far, .quarters = 2 },
            .{ .at = hits, .x = 45, .y = far, .quarters = 2 },
        },
    };
    const meets = back + 5;
    const strung: Tow = .{
        .foe = 2,
        .strung = true,
        .hook = meets,
        .tears = meets,
        .free = free,
        .stops = hits + 2,
        .knots = &.{
            .{ .at = meets, .x = 156 },
            .{ .at = meets + 3, .x = 162, .y = far + 2, .lift = 9, .quarters = 1 },
            .{ .at = meets + 6, .x = 146, .y = ground, .quarters = 2 },
            .{ .at = haul - 3, .x = 132, .y = ground, .quarters = 2 },
            .{ .at = haul, .x = 122, .y = far, .quarters = 2 },
            .{ .at = haul + 3, .x = 109, .y = far, .quarters = 2 },
            .{ .at = free, .x = 95, .y = far, .quarters = 2 },
            .{ .at = hits, .x = 70, .y = far, .quarters = 2 },
            .{ .at = hits + 2, .x = 56, .y = far, .quarters = 2 },
        },
    };
    const twin: Tow = .{
        .foe = 2,
        .hook = back - 2,
        .tears = back + 4,
        .free = free,
        .stops = hits,
        .hand = "hand_l",
        .knots = &.{
            .{ .at = back + 4, .x = 158, .y = far + 2 },
            .{ .at = back + 6, .x = 155, .y = far + 3, .lift = 6, .quarters = -0.9 },
            .{ .at = back + 8, .x = 148, .y = ground, .quarters = -2 },
            .{ .at = haul - 3, .x = 129, .y = ground + 1, .quarters = -2 },
            .{ .at = haul, .x = 121, .y = ground + 1, .quarters = -2 },
            .{ .at = haul + 3, .x = 106, .y = ground, .quarters = -2 },
            .{ .at = free, .x = 84, .y = ground, .quarters = -2 },
            .{ .at = hits, .x = 50, .y = ground, .quarters = -2 },
        },
    };
    const other: duel.Foe = if (pair) .{
        .x = 158 + margin,
        .y = far + 2,
        .held = towed(twin),
        .hits = &.{
            .{ .at = twin.hook, .push = 0, .big = 2, .deg = 170 },
            .{ .at = hits, .push = 0, .deg = 20, .quiet = true },
        },
        .dies = hits + 1,
        .split = -24,
        .fling = .{ -4, -6 },
        .fling_low = .{ -10, -4 },
    } else .{
        .x = 156 + margin,
        .y = far,
        .held = towed(strung),
        .hits = &.{
            .{ .at = meets, .push = 0, .big = 2, .deg = -30 },
            .{ .at = hits + 2, .push = 0, .deg = -20, .quiet = true },
        },
        .dies = hits + 3,
        .whole = true,
        .fling = .{ -9, -7 },
        .fling_low = .{ -9, -6 },
    };
    const alone = level == 1;
    const scene: Scene = .{
        .tows = if (alone) &.{ tapped, tow } else &.{ tapped, tow, if (pair) twin else strung },
        .clashes = &.{ tap_clash, .{ .at = hits, .x = 38 + margin, .size = 8, .way = -1 } },
        .clap = if (pair) .{
            .at = hits,
            .x = 38 + margin,
            .y = far + 2,
            .size = 25,
            .way = -1,
        } else null,
    };
    const caught: duel.Foe = .{
        .x = 92 + margin,
        .y = far,
        .held = towed(tow),
        .hits = &.{
            .{ .at = tap_hits, .push = 2, .hop = 4, .big = 2, .deg = -14 },
            .{ .at = held, .push = 0, .big = 2, .deg = 6 },
            .{ .at = hits, .push = 0, .deg = 200, .quiet = true },
        },
        .dies = hits + 1,
        .whole = alone,
        .split = 24,
        .fling = .{ -24, -8 },
        .fling_low = .{ if (alone) 5 else -3, if (alone) -7 else -4 },
    };
    const stands: duel.Foe = .{
        .x = 30 + margin,
        .y = far,
        .right = true,
        .held = walks_in,
        .hits = &.{.{
            .at = hits,
            .push = if (alone) -10 else -3,
            .hop = if (alone) 8 else 0,
            .time = if (alone) 12 else 7,
            .big = if (pair) 3 else 2,
            .deg = 200,
        }},
        .dies = if (alone) twin_grip.never else hits + 1,
        .split = 24,
        .fling = .{ -16, -7 },
        .fling_low = .{ -3, -4 },
        .lanes = duel.lane(true),
    };
    return .{
        .level = level,
        .x = 10 + margin,
        .keys = &keys,
        .lit = 5,
        .out = start_of(&keys, keys.len - 1) - 4,
        .foes = if (alone)
            &.{ dragged, caught, stands }
        else
            &.{ dragged, caught, other, stands },
        .paint = moved(.{
            .runs = &.{
                .{ start_of(&keys, 7), start_of(&keys, 8) },
                .{ runs, runs + 7 },
                .{ back, haul - 4 },
            },
            .hauls = &.{ .{ tap_haul, tap_free + 1 }, .{ haul, free + 1 } },
        }),
        .behind = drawn(scene, .back),
        .under = drawn(scene, .all),
        .over = drawn(scene, .front),
    };
}

/// the view's left edge in the field: a little back at the start for his crouch, at the end to the
/// pile he slung; it glides home while the pile crumbles
fn view_edge(t: usize) f64 {
    const Stop = struct { at: usize, x: f64 };
    const stops = [_]Stop{
        .{ .at = 0, .x = -9 },
        .{ .at = 18, .x = -9 },
        .{ .at = 44, .x = 0 },
        .{ .at = 74, .x = 0 },
        .{ .at = 98, .x = -22 },
        .{ .at = 112, .x = -22 },
        .{ .at = 128, .x = -9 },
        .{ .at = 200, .x = -9 },
    };
    var k: usize = 0;
    while (t >= stops[k + 1].at) k += 1;
    const u = float(t - stops[k].at) / float(stops[k + 1].at - stops[k].at);
    const glide = u * u * (3 - 2 * u);
    return @round(margin + stops[k].x + (stops[k + 1].x - stops[k].x) * glide);
}

pub fn heavy(comptime level: usize) fn (duel.Cast, []Canvas) anyerror!void {
    return struct {
        fn draw(cast: duel.Cast, out: []Canvas) !void {
            var wide = cast;
            wide.env.width = out[0].w + 2 * margin;
            var field: [132]Canvas = undefined;
            for (field[0..out.len]) |*c| c.* = try wide.env.canvas(9);
            duel.play(wide, field[0..out.len], comptime round(level));
            for (field[0..out.len], out, 0..) |from, to, t| {
                const left: usize = @intFromFloat(view_edge(t));
                for (0..to.h) |y| {
                    const row = from.px[y * from.w + left ..][0..to.w];
                    @memcpy(to.px[y * to.w ..][0..to.w], row);
                }
            }
        }
    }.draw;
}
