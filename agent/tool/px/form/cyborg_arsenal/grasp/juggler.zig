//! the juggler: bodies kept in the air round him, each in a lane of its own, then beaten ahead

const std = @import("std");
const Canvas = @import("../../Canvas.zig");
const kit = @import("../kit.zig");
const palm_parts = @import("palm_parts.zig");
const iron_foot = @import("iron_foot.zig");
const sprung = @import("sprung.zig");
const tossed = @import("tossed.zig");

const float = palm_parts.float;
const ground = palm_parts.ground;
const Cast = palm_parts.Cast;
const Color = palm_parts.Color;
const Act = sprung.Act;
const Fall = sprung.Fall;
const pi = std.math.pi;
const tau = std.math.tau;

const ramps = [3][4]Color{
    .{ .snow, .sky, .blue, .navy },
    .{ .snow, .peach, .pink, .purple },
    .{ .snow, .sand, .orange, .red },
};

/// one way of a body through the air: over `apex`, or straight
const Flight = struct {
    who: usize,
    from: usize,
    to: usize,
    a: [2]f64,
    b: [2]f64,
    apex: ?f64 = null,
    /// how far it leans out of its lane at the top
    out: f64 = 0,
    angles: [2]f64,
    count: usize = 1,

    fn at(own: Flight, t: usize) [2]f64 {
        const long = float(own.to - own.from);
        const past = float(t - own.from);
        const u = past / long;
        const x = palm_parts.mix(own.a[0], own.b[0], u) + own.out * 4 * u * (1 - u);
        const apex = own.apex orelse return .{ x, palm_parts.mix(own.a[1], own.b[1], u) };
        const top = @max(apex, own.a[1] + 0.5, own.b[1] + 0.5);
        const rise = @sqrt(top - own.a[1]);
        const pull = (rise + @sqrt(top - own.b[1])) / long;
        const off = rise - pull * past;
        return .{ x, top - off * off };
    }

    fn angle(own: Flight, t: usize) f64 {
        return palm_parts.mix(
            own.angles[0],
            own.angles[1],
            float(t - own.from) / float(own.to - own.from),
        );
    }
};

/// something struck by a body: where, how hard, who falls where
const Blow = struct {
    t: usize,
    at: [2]f64,
    size: f64,
    falls: []const Fall = &.{},
    wall: f64 = 0,
    soil: bool = false,
    /// the body that struck, on its spot at last
    body: ?struct { who: usize, at: [2]f64 } = null,
};

const Scene = struct {
    acts: []const Act,
    level: usize,
    foes: [6]tossed.Foe,
    big: ?tossed.Big = null,
    /// where a body beaten flat bounces off on its way back to him
    wall: f64 = 0,
    flights: []const Flight = &.{},
    blows: []const Blow = &.{},
    end: usize = 117,
};

/// how a body lies on the plate: on its back and claws ahead when it is to fly flat
fn lies(kind: sprung.Kind) f64 {
    return switch (kind) {
        .volley => pi,
        .smash => pi * 1.25,
        .scoop, .toe, .knee, .boot, .heel, .palm, .lob => tau,
    };
}

const Plan = struct {
    flights: [32]Flight = undefined,
    ways: usize = 0,
    blows: [16]Blow = undefined,
    hits: usize = 0,

    fn fly(plan: *Plan, flight: Flight) void {
        plan.flights[plan.ways] = flight;
        plan.ways += 1;
    }

    fn strike(plan: *Plan, blow: Blow) void {
        plan.blows[plan.hits] = blow;
        plan.hits += 1;
    }

    /// the ways between his touches
    fn make(scene: Scene) Plan {
        var plan: Plan = .{};
        // a big one gives way a little with each blow
        var wall = scene.wall;
        for (scene.flights) |flight| plan.fly(flight);
        for (scene.blows) |blow| plan.strike(blow);
        for (scene.acts, 0..) |act, k| {
            const start = @mod(lies(act.kind), tau);
            const flat = act.kind == .volley or act.kind == .smash;
            const own: Flight = .{
                .who = act.who,
                .from = act.t + 1,
                .to = act.t + 2,
                .a = sprung.met_at(act),
                .b = .{ 0, 0 },
                .apex = if (flat) null else act.apex,
                .angles = .{ start, start },
                .count = act.count,
            };
            if (act.end) |end| {
                var way = own;
                way.to = act.t + end.after;
                way.b = .{ if (scene.big == null) end.x else wall - 15, end.lift };
                if (!flat) way.angles[1] = tau * 0.6;
                plan.fly(way);
                if (end.falls.len > 0) plan.strike(.{
                    .t = way.to,
                    .at = .{ way.b[0] + 7, ground - 7 - end.lift },
                    .size = 13 + 2 * float(@min(4, act.count)),
                    .falls = end.falls,
                    .soil = act.kind == .smash,
                    .body = .{ .who = act.who, .at = way.b },
                    .wall = 1 + float(act.count),
                });
                continue;
            }
            const next = for (scene.acts[k + 1 ..]) |later| {
                if (later.who == act.who) break later;
            } else continue;
            var back = own;
            if (act.kind == .volley) {
                const shove = 0.8 + 0.5 * float(act.count);
                var there = own;
                there.to = act.t + (next.t - act.t) / 3;
                there.b = .{ wall - 15, 10 };
                plan.fly(there);
                plan.strike(.{
                    .t = there.to,
                    .at = .{ wall - 9, ground - 15 },
                    .size = 11 + 2.4 * float(act.count),
                    .wall = shove,
                    .falls = if (scene.big == null)
                        &.{.{ .who = 1, .x = 130, .up = 1.3 }}
                    else
                        &.{},
                });
                if (scene.big != null) wall += shove / 0.3;
                back.from = there.to;
                back.a = there.b;
                back.apex = 22;
            }
            back.to = next.t;
            if (scene.level == 3 and sprung.by_leg(act.kind) and next.kind != .smash)
                back.out = if (act.kind == .heel) -10 else 14;
            back.b = sprung.met_at(next);
            back.angles[1] = lies(next.kind);
            if (back.angles[1] - back.angles[0] < pi / 2.0) back.angles[1] += tau;
            // it waits farther ahead until the one before it is down
            if (act.kind == .toe and next.kind == .smash) back.out = 21;
            plan.fly(back);
        }
        return plan;
    }
};

/// struck: it lands at `x` on its feet
fn knock(foe: *tossed.Foe, fall: Fall) void {
    foe.gone = false;
    if (fall.up == 0) return foe.jolt();
    const was = @mod(foe.angle, tau);
    const air = (fall.up + @sqrt(fall.up * fall.up + 0.68 * foe.lift)) / 0.34;
    foe.send(fall.x, fall.up);
    foe.angle = was;
    foe.turn = (if (was < 0.4) 0 else tau - was) / air;
    if (air > 17) foe.turn = (tau - was) / air;
}

/// one streak of light a touch behind the body
fn streaks(c: Canvas, foe: tossed.Foe, was: [2]f64, count: usize, ramp: *const [4]Color) void {
    const at: [2]f64 = .{ foe.x, ground - palm_parts.mob_middle - foe.lift };
    const back = std.math.atan2(was[1] - at[1], was[0] - at[0]);
    const speed = std.math.hypot(was[1] - at[1], was[0] - at[0]);
    if (speed < 1.2) return;
    for (0..count) |k| {
        const side = (float(k) - float(count - 1) / 2) * 4;
        const root: [2]f64 = .{ at[0] - @sin(back) * side, at[1] + @cos(back) * side };
        const free = if (@sin(back) > 0.2) (ground + 1 - root[1]) / @sin(back) else 99;
        const long = @min(free, 7 + @min(20, speed * 3.2) + 3 * float((k + 1) % 2));
        palm_parts.blade(c, root, back, long, 4.4, ramp[2]);
        palm_parts.blade(c, root, back, long * 0.8, 2.6, ramp[1]);
        palm_parts.blade(c, root, back, long * 0.6, 1.4, ramp[0]);
    }
}

/// where the plate met it
fn touch(c: Canvas, act: Act, age: usize, level: usize) void {
    const met = sprung.met_at(act);
    const middle: [2]f64 = .{ met[0], ground - palm_parts.mob_middle - met[1] };
    const from: [2]f64 = .{ act.x, middle[1] + @as(f64, if (act.kind == .volley) 2 else 14) };
    const aim = std.math.atan2(from[1] - middle[1], from[0] - middle[0]);
    const at = palm_parts.polar(middle, aim, 9);
    kit.burst(c, at, age, act.t, 7 + 1.4 * float(act.count), &ramps[level - 1]);
    switch (level) {
        1 => kit.clods(c, .{ act.x, ground }, age, act.t, .{ .n = 5, .up = 1.8, .grass = true }),
        2 => palm_parts.scatter(c, age, at, act.t, .{
            .count = 4,
            .spread = 3,
            .speed = 2.4,
            .life = 15,
            .ramp = &.{ .ink, .purple, .pink, .peach, .snow },
        }),
        else => kit.sparks(c, at, age, act.t, .{
            .n = 7,
            .aim = -90,
            .fan = 80,
            .speed = 6,
            .colors = &ramps[2],
        }),
    }
}

/// a crooked bolt from one body to the next
fn bolt(c: Canvas, a: [2]f64, b: [2]f64, t: usize) void {
    var was = a;
    for (1..7) |k| {
        const off = if (k == 6) 0 else (palm_parts.noise(k, t / 2) - 0.5) * 10;
        const p = kit.mix(a, b, float(k) / 6);
        const to: [2]f64 = .{ p[0] + off * 0.5, p[1] + off };
        c.line(was[0], was[1], to[0], to[1], &.{ .red, .sand, .orange });
        was = to;
    }
}

/// a body driven into the ground: earth stands up in spikes, then the level's own
fn crater(c: Canvas, x: f64, age: usize, level: usize, seed: usize) void {
    if (age > 36) return;
    const size = float(level);
    const now = float(age);
    palm_parts.cracks(c, x, (13 + 5 * size) * @min(1, (now + 1) / 3), 5 + level, seed, 1.7 -
        now / 20);
    if (level == 3) palm_parts.glow(c, x, 28 * @min(1, 2 - now / 17), .orange, age);
    for ([2]f64{ -1, 1 }) |side| palm_parts.puff(
        c,
        age,
        .{ x + side * 12, ground + 1 },
        seed + 3,
        .{ .push = side * (2 + size * 0.4), .size = 3 + size * 0.5 },
    );
    if (age < 7) for (0..5) |k| {
        const lean = (float(k) - 2) * 0.42;
        const grow = @min(1, (now + 1) / 2) * (1 - @max(0, now - 3) / 4);
        const long = (17 + 4 * size - @abs(float(k) - 2) * 4) * grow;
        const root: [2]f64 = .{ x + (float(k) - 2) * 5, ground + 1 };
        const aim = palm_parts.up + lean;
        const own: [3]Color = ([3][3]Color{
            .{ .wine, .rust, .sky },
            .{ .purple, .pink, .peach },
            .{ .red, .orange, .sand },
        })[level - 1];
        palm_parts.blade(c, root, aim, long, 8, own[0]);
        palm_parts.blade(c, root, aim, long * 0.8, 5, own[1]);
        palm_parts.blade(c, root, aim, long * 0.55, 2.6, own[2]);
    };
    switch (level) {
        1 => kit.clods(c, .{ x, ground }, age, seed, .{ .n = 9, .up = 3.4, .grass = true }),
        2 => palm_parts.scatter(c, age, .{ x, ground - 2 }, seed, .{
            .count = 8,
            .spread = 2.6,
            .speed = 3.4,
            .ramp = &.{ .ink, .purple, .pink, .peach, .snow },
        }),
        else => for (0..8) |k| {
            const far = (float(k) - 3.5) * 5 * @min(1, (now + 2) / 6);
            const long = (5 + 8 * palm_parts.noise(k, age / 3)) * (1 - now / 36);
            iron_foot.tongue(c, .{ x + far, ground + 1 + float(k % 2) }, palm_parts.up, long);
        },
    }
}

fn play(cast: Cast, out: []Canvas, scene: Scene) !void {
    var foes = scene.foes;
    var big = scene.big;
    var sink: f64 = 0;
    const level = scene.level;
    const ramp = &ramps[level - 1];
    const plan: Plan = .make(scene);
    const blows = plan.blows[0..plan.hits];
    const show: sprung.Show = .{
        .acts = scene.acts,
        .level = level,
        .ramp = ramp,
        .end = scene.end,
    };
    for (out, 0..) |c, t| {
        var were: [6][2]f64 = undefined;
        for (foes, &were) |foe, *was| was.* = .{
            foe.x,
            ground - palm_parts.mob_middle - foe.lift,
        };
        for (blows) |blow| if (blow.t == t) {
            if (blow.body) |body| {
                foes[body.who].x = body.at[0];
                foes[body.who].lift = body.at[1];
            }
            for (blow.falls) |fall| knock(&foes[fall.who], fall);
            if (big) |*wall| if (blow.wall > 0) wall.hit(blow.wall);
        };
        var counts: [6]usize = @splat(0);
        // its last fall is no streak of the new way
        var turned: [6]bool = @splat(false);
        for (plan.flights[0..plan.ways]) |way| {
            if (t < way.from or t >= way.to) continue;
            const at = way.at(t);
            foes[way.who].hold(at[0], at[1], way.angle(t));
            counts[way.who] = way.count;
            if (t == way.from and way.apex == null) turned[way.who] = true;
        }
        for (scene.acts, 0..) |act, k| {
            const foe = &foes[act.who];
            const first = for (scene.acts[0..k]) |was| {
                if (was.who == act.who) break false;
            } else true;
            const met = sprung.met_at(act);
            // it walks into his reach
            if (first and t >= 4 and t < act.t)
                foe.x = palm_parts.mix(foe.x, met[0], 1 / float(act.t - t));
            if (act.t != t) continue;
            foe.hold(met[0], met[1], lies(act.kind));
            foe.flash = 2;
            counts[act.who] = act.count;
            turned[act.who] = true;
        }
        for (&foes) |*foe| foe.step();
        if (big) |*wall| {
            wall.step();
            const last = blows[blows.len - 1].t;
            sink += ((if (t > last + 1 and t < 112) @as(f64, 7) else 0) - sink) * 0.25;
            try iron_foot.kneeler(c, cast, wall.*, sink);
        }
        for (blows, 0..) |blow, k| if (palm_parts.since(t, blow.t)) |age| {
            if (blow.soil) {
                crater(c, blow.at[0], age, level, k + 3);
                continue;
            }
            palm_parts.puff(c, age, .{ blow.at[0], ground + 1 }, 3, .{ .push = 2.4 });
            palm_parts.puff(c, age, .{ blow.at[0], ground + 1 }, 6, .{ .push = -2.4 });
        };
        if (level == 3 and t % 7 < 4) {
            var was: ?[2]f64 = null;
            for ([3]usize{ 1, 0, 2 }) |k| if (counts[k] > 1) {
                const at: [2]f64 = .{ foes[k].x, ground - palm_parts.mob_middle - foes[k].lift };
                if (was) |before| bolt(c, before, at, t);
                was = at;
            };
        }
        for (foes, 0..) |foe, k| if (!foe.gone and !turned[k]) {
            streaks(c, foe, were[k], counts[k], ramp);
        };
        for (foes, 0..) |foe, k| foe.show(c, cast, t + 5 * k);
        for (blows, 0..) |blow, k| if (palm_parts.since(t, blow.t)) |age| {
            if (!blow.soil) kit.burst(c, blow.at, age, k, blow.size, ramp);
        };
        for (scene.acts) |act| if (palm_parts.since(t, act.t)) |age| touch(c, act, age, level);
        sprung.draw(c, cast, show, t);
    }
}

fn row(comptime spots: []const f64) [6]tossed.Foe {
    var out: [6]tossed.Foe = @splat(.{ .x = 0, .gone = true });
    for (spots, 0..) |x, k| out[k] = .{ .x = x };
    return out;
}

// one body, ahead of him all the way; walked under; thrown over the first into the second
const alone = [_]Act{
    .{ .t = 10, .kind = .scoop, .x = 44, .who = 0, .count = 1, .apex = 30 },
    .{ .t = 26, .kind = .knee, .x = 48, .who = 0, .count = 2, .apex = 35 },
    .{ .t = 43, .kind = .boot, .x = 53, .who = 0, .count = 3, .apex = 37 },
    .{ .t = 61, .kind = .palm, .x = 68, .who = 0, .count = 3, .apex = 37 },
    .{ .t = 75, .kind = .palm, .x = 80, .who = 0, .count = 3, .apex = 37 },
    .{ .t = 90, .kind = .lob, .x = 88, .who = 0, .count = 3, .apex = 33, .end = .{
        .after = 9,
        .x = 128,
        .falls = &.{
            .{ .who = 0, .x = 118, .up = 2.6 },
            .{ .who = 1, .x = 154, .up = 3.4 },
            .{ .who = 2, .x = 186, .up = 3 },
        },
    } },
};

// one ahead, one behind him
const pair = [_]Act{
    .{ .t = 10, .kind = .scoop, .x = 66, .who = 0, .apex = 34 },
    .{ .t = 20, .kind = .heel, .x = 66, .who = 1, .apex = 36 },
    .{ .t = 30, .kind = .knee, .x = 67, .who = 0, .count = 2 },
    .{ .t = 40, .kind = .heel, .x = 68, .who = 1, .count = 2 },
    .{ .t = 50, .kind = .boot, .x = 69, .who = 0, .count = 3, .apex = 39 },
    .{ .t = 60, .kind = .heel, .x = 70, .who = 1, .count = 3, .apex = 40 },
    .{ .t = 70, .kind = .boot, .x = 72, .who = 0, .count = 4, .apex = 34, .end = .{
        .after = 10,
        .x = 128,
        .falls = &.{
            .{ .who = 0, .x = 128, .up = 2 },
            .{ .who = 2, .x = 162, .up = 3.4 },
            .{ .who = 3, .x = 190, .up = 3 },
        },
    } },
    .{ .t = 80, .kind = .palm, .x = 78, .who = 1, .count = 4, .apex = 39 },
    .{ .t = 93, .kind = .lob, .x = 84, .who = 1, .count = 4, .apex = 32, .end = .{
        .after = 8,
        .x = 120,
        .falls = &.{
            .{ .who = 1, .x = 112, .up = 2.4 },
            .{ .who = 0, .x = 146, .up = 3 },
            .{ .who = 2, .x = 176, .up = 3 },
        },
    } },
};

// one ahead, one behind, one over his head
const three = [_]Act{
    .{ .t = 10, .kind = .scoop, .x = 66, .who = 0, .apex = 36 },
    .{ .t = 18, .kind = .heel, .x = 70, .who = 1, .apex = 34 },
    .{ .t = 26, .kind = .toe, .x = 72, .who = 2, .apex = 34 },
    .{ .t = 34, .kind = .palm, .x = 73, .who = 0, .count = 2 },
    .{ .t = 42, .kind = .heel, .x = 74, .who = 1, .count = 2, .apex = 35 },
    .{ .t = 50, .kind = .boot, .x = 74, .who = 2, .count = 2, .apex = 35 },
    .{ .t = 58, .kind = .palm, .x = 75, .who = 0, .count = 3 },
    .{ .t = 66, .kind = .heel, .x = 77, .who = 1, .count = 3, .apex = 36 },
    .{ .t = 74, .kind = .boot, .x = 78, .who = 2, .count = 3, .apex = 32, .end = .{
        .after = 9,
        .x = 131,
        .falls = &.{
            .{ .who = 2, .x = 126, .up = 1.6 },
            .{ .who = 3, .x = 194, .up = 3.4 },
        },
    } },
    .{ .t = 81, .kind = .lob, .x = 79, .who = 0, .count = 4, .apex = 32, .end = .{
        .after = 9,
        .x = 117,
        .falls = &.{
            .{ .who = 0, .x = 112, .up = 1.6 },
            .{ .who = 2, .x = 176, .up = 3.4 },
        },
    } },
    .{ .t = 94, .kind = .lob, .x = 82, .who = 1, .count = 4, .apex = 32, .end = .{
        .after = 8,
        .x = 107,
        .falls = &.{
            .{ .who = 1, .x = 106, .up = 1.4 },
            .{ .who = 0, .x = 142, .up = 3 },
        },
    } },
};

pub fn light(comptime level: usize) fn (Cast, []Canvas) anyerror!void {
    const spots = comptime ([3][]const f64{
        &.{ 62, 142, 163 },
        &.{ 84, 45, 142, 163 },
        &.{ 84, 49, 108, 146 },
    })[level - 1];
    return struct {
        fn draw(cast: Cast, out: []Canvas) anyerror!void {
            const acts = ([3][]const Act{ &alone, &pair, &three })[level - 1];
            var foes = comptime row(spots);
            if (level > 1) foes[1].flip = false;
            try play(cast, out, .{ .acts = acts, .level = level, .foes = foes });
        }
    }.draw;
}

// beaten flat into the row; then after it into the air and down
const one_down = [_]Act{
    .{ .t = 10, .kind = .scoop, .x = 44, .who = 0, .apex = 28 },
    .{ .t = 27, .kind = .volley, .x = 48, .who = 0, .count = 2, .end = .{
        .after = 8,
        .x = 114,
        .lift = 5,
        .falls = &.{
            .{ .who = 0, .x = 97, .up = 2.4 },
            .{ .who = 1, .x = 142, .up = 3.6 },
            .{ .who = 2, .x = 168, .up = 2.4 },
        },
    } },
    .{ .t = 54, .kind = .scoop, .x = 79, .who = 0, .apex = 38 },
    .{ .t = 82, .kind = .smash, .x = 84, .who = 0, .count = 3, .end = .{
        .after = 5,
        .x = 120,
        .lift = 0,
        .falls = &.{
            .{ .who = 0, .x = 128, .up = 2.6 },
            .{ .who = 1, .x = 160, .up = 4 },
            .{ .who = 2, .x = 194, .up = 4 },
        },
    } },
};

// it bounces back and is beaten again; then two are smashed, the second farther
const two_down = [_]Act{
    .{ .t = 9, .kind = .scoop, .x = 44, .who = 0, .apex = 28 },
    .{ .t = 23, .kind = .volley, .x = 48, .who = 0, .count = 2 },
    .{ .t = 41, .kind = .volley, .x = 54, .who = 0, .count = 3, .end = .{
        .after = 7,
        .x = 115,
        .lift = 5,
        .falls = &.{
            .{ .who = 0, .x = 92, .up = 1.8 },
            .{ .who = 1, .x = 121, .up = 4 },
            .{ .who = 2, .x = 166, .up = 2.6 },
        },
    } },
    .{ .t = 62, .kind = .scoop, .x = 74, .who = 0, .apex = 37 },
    .{ .t = 74, .kind = .toe, .x = 101, .who = 1, .apex = 37 },
    .{ .t = 90, .kind = .smash, .x = 102, .who = 0, .count = 4, .end = .{
        .after = 5,
        .x = 129,
        .lift = 0,
        .falls = &.{.{ .who = 0, .x = 125, .up = 1.4 }},
    } },
    .{ .t = 98, .kind = .smash, .x = 104, .who = 1, .count = 4, .end = .{
        .after = 5,
        .x = 152,
        .lift = 0,
        .falls = &.{
            .{ .who = 1, .x = 160, .up = 2.4 },
            .{ .who = 2, .x = 196, .up = 3.6 },
        },
    } },
};

// the smash throws up the whole row; one beat goes through all three
const all_up = [_]Act{
    .{ .t = 9, .kind = .scoop, .x = 44, .who = 0, .apex = 28 },
    .{ .t = 23, .kind = .volley, .x = 48, .who = 0, .count = 4, .end = .{
        .after = 7,
        .x = 110,
        .lift = 5,
        .falls = &.{
            .{ .who = 0, .x = 82, .up = 3.4 },
            .{ .who = 1, .x = 122, .up = 3.4 },
            .{ .who = 2 },
        },
    } },
    .{ .t = 44, .kind = .scoop, .x = 64, .who = 0, .apex = 41 },
    .{ .t = 66, .kind = .smash, .x = 70, .who = 0, .count = 5, .end = .{
        .after = 5,
        .x = 104,
        .lift = 0,
        .falls = &.{},
    } },
    .{ .t = 94, .kind = .volley, .x = 84, .who = 0, .count = 5, .end = .{
        .after = 13,
        .x = 196,
        .lift = 4,
        .falls = &.{},
    } },
};
const thrown_up = [_]Flight{
    .{
        .who = 0,
        .from = 71,
        .to = 94,
        .a = .{ 104, 0 },
        .b = .{ 104, 7 },
        .apex = 34,
        .angles = .{ pi * 1.25, 3 * pi },
        .count = 0,
    },
    .{
        .who = 1,
        .from = 72,
        .to = 97,
        .a = .{ 124, 0 },
        .b = .{ 130, 7 },
        .apex = 39,
        .angles = .{ 0, pi },
        .count = 0,
    },
    .{
        .who = 2,
        .from = 74,
        .to = 99,
        .a = .{ 150, 0 },
        .b = .{ 157, 7 },
        .apex = 36,
        .angles = .{ 0, pi },
        .count = 0,
    },
    .{
        .who = 1,
        .from = 97,
        .to = 106,
        .a = .{ 130, 7 },
        .b = .{ 214, 5 },
        .angles = .{ pi, pi },
        .count = 4,
    },
    .{
        .who = 2,
        .from = 99,
        .to = 106,
        .a = .{ 157, 7 },
        .b = .{ 224, 5 },
        .angles = .{ pi, pi },
        .count = 3,
    },
};
const through = [_]Blow{
    .{ .t = 71, .at = .{ 108, ground - 4 }, .size = 20, .soil = true },
    .{ .t = 97, .at = .{ 124, ground - 15 }, .size = 12, .falls = &.{.{ .who = 1 }} },
    .{ .t = 99, .at = .{ 149, ground - 15 }, .size = 13, .falls = &.{.{ .who = 2 }} },
};

pub fn heavy(comptime level: usize) fn (Cast, []Canvas) anyerror!void {
    return struct {
        fn draw(cast: Cast, out: []Canvas) anyerror!void {
            try play(cast, out, .{
                .acts = ([3][]const Act{ &one_down, &two_down, &all_up })[level - 1],
                .level = level,
                .foes = comptime row(&.{ 62, 126, 152 }),
                .wall = 126,
                .flights = if (level == 3) &thrown_up else &.{},
                .blows = if (level == 3) &through else &.{},
                .end = 114,
            });
        }
    }.draw;
}

/// the body goes to and fro between him and the wall, faster and harder
pub fn walled(cast: Cast, out: []Canvas) anyerror!void {
    const acts = [_]Act{
        .{ .t = 10, .kind = .scoop, .x = 44, .who = 0, .apex = 28 },
        .{ .t = 27, .kind = .volley, .x = 48, .who = 0, .count = 1 },
        .{ .t = 52, .kind = .volley, .x = 54, .who = 0, .count = 2 },
        .{ .t = 73, .kind = .volley, .x = 60, .who = 0, .count = 3 },
        .{ .t = 91, .kind = .volley, .x = 66, .who = 0, .count = 4, .end = .{
            .after = 5,
            .x = 117,
            .lift = 9,
            .falls = &.{.{ .who = 0, .x = 92, .up = 3.4 }},
        } },
    };
    try play(cast, out, .{
        .acts = &acts,
        .level = 2,
        .foes = row(&.{62}),
        .big = .{ .x = 128 },
        .wall = 128,
        .end = 112,
    });
}
