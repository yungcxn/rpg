//! the heavy: a sphere set in the air, a ring closed on it with every press in time, struck, burst

const std = @import("std");
const palette = @import("palette");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const charge = @import("../../cannon/charge.zig");
const ease = @import("engine:ease.zig");
const kit = @import("../kit.zig");
const pieces = @import("pieces.zig");
const jaw_rings = @import("jaw_rings.zig");
const thrown_crab = @import("thrown_crab.zig");
const struck_blow = @import("struck_blow.zig");
const shoved_giant = @import("shoved_giant.zig");

const Color = palette.Color;
const Cast = cyborg_ideas.Cast;
const Key = cyborg_ideas.Key;
const float = form_fx.float;
const noise = form_fx.noise;
const since = cyborg_ideas.since;
const ground = form_fx.ground;
const tau = std.math.tau;

const radius = 7;
const water = [4]Color{ .navy, .blue, .sky, .snow };
/// a level's second light: the sphere stays blue, its edge, trail, sparks and blades take this one
const accents = [3][4]Color{
    water,
    .{ .wine, .red, .orange, .snow },
    .{ .purple, .pink, .peach, .snow },
};

const walk_in = [_]Key{
    .{ .move = "walk", .frame = 2, .hold = 4, .go = 4 },
    .{
        .move = "walk",
        .frame = 3,
        .hold = 4,
        .go = 4,
    },
    .{ .move = "walk", .frame = 4, .hold = 4, .go = 4 },
    .{
        .move = "walk",
        .frame = 5,
        .hold = 4,
        .go = 4,
    },
};
const sets_it = [_]Key{
    .{ .move = "bu_push", .frame = 0, .hold = 4, .go = -2 },
    .{ .move = "bu_push", .frame = 1, .hold = 5, .go = 4, .out = .cubic },
    .{ .move = "bu_push", .frame = 2, .hold = 3, .go = -2 },
};

/// frames a ring takes to close, each quicker than the one before, and the breath between two
const closes = [3]usize{ 16, 13, 10 };
const breath_after = 3;
/// from the start of the wait to the press, as the poses before it leave room
const waits_for = [3]u8{ 12, 9, 6 };
const too_late = 4;

/// a press in time: he waits with the fist drawn back, it lands on the sphere at once
fn jabs(comptime k: usize, comptime late: u8) [4]Key {
    const drawn = @min(6, waits_for[k]) - 1;
    return .{
        .{ .move = "bu_snap", .frame = 0, .hold = waits_for[k] - drawn, .go = -1 },
        .{ .move = "bu_jab", .frame = 0, .hold = drawn + late, .go = -5, .out = .cubic },
        .{ .move = "bu_jab", .frame = 2, .hold = 4, .go = 9, .out = .expo },
        .{ .move = "bu_jab", .frame = 3, .hold = 3, .go = -3 },
    };
}

/// the last ring: he wrenches it shut, the arm goes back and strikes at once
fn strikes(comptime k: usize, comptime move: []const u8, comptime rests: u8) [6]Key {
    return .{
        .{ .move = "bu_snap", .frame = 0, .hold = waits_for[k] },
        .{ .move = "bu_snap", .frame = 1, .hold = 2 },
        .{ .move = move, .frame = 0, .hold = 2, .go = -5 },
        .{ .move = move, .frame = 1, .hold = 3, .go = -3 },
        .{ .move = move, .frame = 2, .hold = 4, .go = 11, .out = .expo },
        .{ .move = move, .frame = 3, .hold = rests, .go = -1 },
    };
}

/// the hand held open, then wrenched shut: the ring slams on the first frame of the second pose
fn clench(comptime opens: u8) [2]Key {
    return .{
        .{ .move = "bu_clench", .frame = 0, .hold = opens, .go = 1 },
        .{ .move = "bu_clench", .frame = 1, .hold = 3, .go = -2, .out = .cubic },
    };
}
const lets_burst = [_]Key{
    .{ .move = "bu_clench", .frame = 2, .hold = 2 },
    .{ .move = "bu_clench", .frame = 3, .hold = 5, .go = -1 },
    .{ .move = "bu_clench", .frame = 4, .hold = 6, .go = 5, .out = .cubic },
    .{ .move = "bu_clench", .frame = 5, .hold = 6 },
    .{ .move = "bu_clench", .frame = 6, .hold = 5 },
};

fn walks_on(comptime steps: usize) [steps + 1]Key {
    var out: [steps + 1]Key = undefined;
    for (out[0..steps], 0..) |*key, i| {
        key.* = .{ .move = "walk", .frame = i % 6, .hold = 4, .go = 4 };
    }
    out[steps] = .{ .move = "idle", .hold = 12 };
    return out;
}

const Foe = struct { x: f64, heavy: bool = false };
const Scene = struct {
    level: usize,
    keys: []const Key,
    start: f64,
    /// the keys on which it is set, struck, and hammered last
    sets: usize,
    foes: []const Foe,
    target: usize,
    /// px a hammer drives the foe back
    drives: f64,
    blow: struck_blow.Kind,
    /// frames from the blow to the target, and to the foe it goes through
    flight: usize,
    passes: ?usize = null,
    /// a third ring is pressed too late: it breaks, the sphere creeps off with the two it has
    late: bool = false,
};

const scenes = [5]Scene{
    .{
        .level = 1,
        .keys = &(walk_in[0..3].* ++ sets_it ++ strikes(0, "bu_jab", 3) ++ clench(6) ++
            lets_burst ++ walks_on(7)),
        .start = 18,
        .sets = 4,
        .foes = &.{ .{ .x = 100 }, .{ .x = 143 } },
        .target = 0,
        .drives = 7,
        .blow = .straight,
        .flight = 5,
    },
    .{
        .level = 2,
        .keys = &(walk_in[0..1].* ++ sets_it ++ jabs(0, 0) ++ strikes(1, "bu_backfist", 4) ++
            clench(5) ++ clench(3) ++ lets_burst ++ walks_on(6)),
        .start = 20,
        .sets = 2,
        .foes = &.{ .{ .x = 97 }, .{ .x = 139 } },
        .target = 0,
        .drives = 11,
        .blow = .back_fist,
        .flight = 5,
    },
    .{
        .level = 3,
        .keys = &(sets_it ++ jabs(0, 0) ++ jabs(1, 0) ++
            strikes(2, "bu_deep", 6) ++ clench(5) ++ clench(3) ++ clench(2) ++ lets_burst ++
            walks_on(3)),
        .start = 23,
        .sets = 1,
        .foes = &.{ .{ .x = 83 }, .{ .x = 113 }, .{ .x = 156 } },
        .target = 1,
        .drives = 5,
        .blow = .hook,
        .flight = 8,
        .passes = 4,
    },
    .{
        .level = 3,
        .keys = &(sets_it ++ jabs(0, 0) ++ jabs(1, 0) ++
            strikes(2, "bu_deep", 8) ++ clench(5) ++ clench(5) ++ clench(5) ++ lets_burst ++
            walks_on(2)),
        .start = 23,
        .sets = 1,
        .foes = &.{ .{ .x = 83 }, .{ .x = 125, .heavy = true } },
        .target = 1,
        .drives = 5,
        .blow = .hook,
        .flight = 10,
        .passes = 4,
    },
    .{
        .level = 2,
        .keys = &(sets_it ++ jabs(0, 0) ++ jabs(1, 0) ++ jabs(2, too_late) ++
            [_]Key{.{ .move = "bu_snap", .frame = 0, .hold = 7, .go = -2 }} ++
            cyborg_ideas.stand("idle", 24) ++ walks_on(5)),
        .start = 20,
        .sets = 1,
        .foes = &.{ .{ .x = 93 }, .{ .x = 135 } },
        .target = 0,
        .drives = 11,
        .blow = .straight,
        .flight = 26,
        .late = true,
    },
};

/// frames the fist stays in the sphere
const stopped = 2;

/// every frame the scene turns on, read off the keys
const Beats = struct {
    born: usize,
    /// a ring starts wide, and is pressed on as it touches
    opens: [3]usize = undefined,
    snaps: [3]usize = undefined,
    winds: usize,
    struck: usize,
    /// where it goes through a foe on its way
    through: ?usize,
    touch: usize,
    slams: [3]usize = undefined,
    burst: usize,

    fn of(s: Scene) Beats {
        const n = s.level;
        const born = cyborg_ideas.start_of(s.keys, s.sets) + 1;
        const wind = s.sets + 4 * n;
        const struck = cyborg_ideas.start_of(s.keys, if (s.late) wind + 4 else wind + 2);
        const touch = struck + s.flight + @as(usize, if (s.late) 0 else stopped);
        var beats: Beats = .{
            .born = born,
            .winds = if (s.late) struck else cyborg_ideas.start_of(s.keys, wind),
            .struck = struck,
            .through = if (s.passes) |passes|
                struck + stopped + passes
            else
                null,
            .touch = touch,
            .burst = if (s.late)
                touch + 17
            else
                cyborg_ideas.start_of(s.keys, wind + 4 + 2 * n + 2),
        };
        var opens = born + breath_after;
        for (0..closers(s)) |k| {
            beats.opens[k] = opens;
            beats.snaps[k] = opens + closes[k];
            opens = beats.snaps[k] + breath_after;
        }
        for (0..n) |k| beats.slams[k] = if (s.late)
            touch + 5 + 6 * k
        else
            cyborg_ideas.start_of(s.keys, wind + 5 + 2 * k);
        return beats;
    }
};

/// rings that come: the one pressed too late is one more than it wears
fn closers(s: Scene) usize {
    return s.level + @intFromBool(s.late);
}

/// rings on it now
fn worn(s: Shot) usize {
    var n: usize = 0;
    for (s.beats.snaps[0..s.scene.level]) |at| n += @intFromBool(s.t >= at);
    return n;
}

const Shot = struct {
    scene: Scene,
    beats: Beats,
    cast: Cast,
    muzzle: [2]f64,
    hang: [2]f64,
    /// where a jab finds it
    jabbed: [3][2]f64,
    t: usize,
};

const Blow = struct { at: usize, push: f64, up: f64 = 0 };
const Blows = struct {
    list: [8]Blow = undefined,
    n: usize = 0,

    fn add(blows: *Blows, blow: Blow) void {
        blows.list[blows.n] = blow;
        blows.n += 1;
    }
};

fn blows_on(s: Scene, b: Beats, foe: usize) Blows {
    var blows: Blows = .{};
    const on = s.foes[foe];
    if (foe == s.target) {
        blows.add(.{ .at = b.touch, .push = if (on.heavy) 2 else 4 });
        for (b.slams[0..s.level]) |at| blows.add(.{ .at = at, .push = s.drives });
        blows.add(.{
            .at = b.burst,
            .push = if (on.heavy) 7 else ([3]f64{ 2, -5, -6 })[s.level - 1],
            .up = if (on.heavy) 0 else ([3]f64{ 3.6, 4.8, 5 })[s.level - 1],
        });
        return blows;
    }
    if (foe < s.target) {
        blows.add(.{ .at = b.through.?, .push = -9, .up = 2.4 });
        // the blades that fly back find it on the ground
        blows.add(.{ .at = b.burst + 3, .push = -4, .up = 2.8 });
        return blows;
    }
    switch (s.level) {
        1 => blows.add(.{ .at = b.burst + cut_after, .push = 10 }),
        2 => {
            // the first is rammed into it, the burst throws both
            blows.add(.{ .at = b.slams[1] + 1, .push = 5 });
            blows.add(.{ .at = b.burst, .push = 15, .up = 3.4 });
        },
        else => blows.add(.{ .at = b.burst + 1, .push = 8, .up = 3.4 }),
    }
    return blows;
}
const cut_after = 3;

fn place(foe: Foe, blows: Blows, t: usize) f64 {
    var x = foe.x;
    for (blows.list[0..blows.n]) |blow| {
        const age = since(t, blow.at) orelse continue;
        // a big one goes a step in two frames and settles, a small one slides
        const shoved = if (foe.heavy)
            ([4]f64{ 0.5, 0.9, 1.06, 1 })[@min(3, age)]
        else
            ease.out(.cubic, @min(1, float(age + 1) / 6));
        x += blow.push * if (blow.up > 0)
            @min(1, float(age) / float(thrown_crab.air(blow.up)))
        else
            shoved;
    }
    return x;
}

fn draw_foe(c: Canvas, s: Shot, index: usize) !void {
    const foe = s.scene.foes[index];
    const blows = blows_on(s.scene, s.beats, index);
    var newest: ?usize = null;
    var flash = false;
    var thrown: ?Blow = null;
    var blows_so_far: usize = 0;
    for (blows.list[0..blows.n]) |blow| if (since(s.t, blow.at)) |age| {
        newest = age;
        blows_so_far += 1;
        const big = index != s.scene.target or blow.at == s.beats.touch or blow.at == s.beats.burst;
        flash = big and age == 0;
        thrown = if (blow.up > 0) blow else null;
    };
    const jolt: f64 = if (foe.heavy) 0 else switch (newest orelse 9) {
        1 => 1,
        2 => -1,
        else => 0,
    };
    const x = place(foe, blows, s.t) + jolt;
    // what is nailed can not come to itself between two hammers
    const nailed = index == s.scene.target and s.t >= s.beats.touch and s.t < s.beats.burst;
    if (foe.heavy) {
        // it was on its way to him
        const came = if (s.t < s.beats.touch) @round(float(s.beats.touch - s.t) * 0.22) else 0;
        return shoved_giant.draw(c, s.cast, x + came, .{
            .flash = flash,
            .since_blow = newest,
            .blows = blows_so_far,
            .nailed = nailed,
            .walks = if (newest == null) s.t / 6 else null,
        });
    }
    if (thrown) |blow| {
        const age = s.t - blow.at;
        const state = thrown_crab.state(age, blow.up);
        thrown_crab.dust(c, x, age, blow.up);
        if (!state.stands) return thrown_crab.draw(c, s.cast, x, .{
            .lift = state.lift,
            .turn = state.turn,
            .flash = flash,
        });
    }
    const aching = if (newest) |age| nailed or age < 12 else false;
    const hurt: ?usize = if (aching) @min(2, newest.? / 3) else null;
    try kit.crab(c, s.cast, s.t, x, .{ .flash = flash, .hurt = hurt });
}

// the sphere

/// a big ball of light: dark rim, bands that turn, a white heart; `heat` 0 blue, 1 the level's
/// light, 2 white
fn ball(c: Canvas, on: [2]f64, r: f64, wide: f64, heat: usize, s: Shot) void {
    const at = [2]f64{ @round(on[0]), @round(on[1]) };
    const accent = accents[@max(1, worn(s)) - 1];
    const ramp = if (heat == 0) water else accent;
    const turn = float(s.t) * 0.24;
    var dy = -@ceil(r) - 2;
    while (dy <= r + 2) : (dy += 1) {
        if (at[1] + dy > ground + 1) break;
        var dx = -@ceil(r * wide) - 2;
        while (dx <= r * wide + 2) : (dx += 1) {
            const nx = dx / (r * wide);
            const ny = dy * wide / r;
            const d = std.math.hypot(nx, ny);
            if (d > 1 + 1.2 / r) continue;
            if (d > 1) {
                c.put(at[0] + dx, at[1] + dy, .ink);
                continue;
            }
            const nz = @sqrt(@max(0, 1 - d * d));
            const around = std.math.atan2(nx, nz + 0.2) + turn;
            const band = @sin(around * 2 + ny * 4 + @sin(ny * 5 + turn) * 0.8);
            const lit = nz * 1.5 - ny * 0.9 - nx * 0.5 + band * 0.55 + float(heat) * 0.7;
            const rim = d > 1 - 1.4 / r and ny > -0.2;
            const shade: usize = @intFromFloat(std.math.clamp(@round(lit + 0.3), 0, 3));
            c.put(at[0] + dx, at[1] + dy, if (rim) accent[@min(2, 1 + heat)] else ramp[shade]);
        }
    }
    const beat: f64 = if (s.t % 4 < 2) 0.6 else 0;
    c.disc(at[0] + 0.5, at[1] - 0.5, r * 0.3 + beat + float(heat) * 0.6, .snow, 1);
}

const Look = struct { rings: usize, fresh: usize = 9, r: f64 = radius };

/// the rings round it while it hangs, each turning its own way
fn girdle(c: Canvas, at: [2]f64, s: Shot, look: Look, side: pieces.Side) void {
    const accent = accents[s.scene.level - 1];
    for (0..look.rings) |k| {
        const newest = k + 1 == look.rings and look.fresh < 4;
        const how: pieces.Ring = .{
            .r = look.r + 4.4 + float(k) * 3.4,
            .turn = float(s.t) * ([3]f64{ 0.17, -0.13, 0.1 })[k],
            .tilt = ([3]f64{ 0.5, -0.7, 0.9 })[k],
            .thick = 2,
            .lit = if (newest) .{ .snow, .snow } else .{ .sand, .orange },
            .dark = .{ .rust, .wine },
        };
        if (side == .front) for ([2]f64{ 1, -2 }) |off| {
            var edge = how;
            edge.r = how.r + off;
            edge.thick = 1;
            const light = if (s.scene.level > 1 and off < 0) accent[1] else Color.ink;
            edge.lit = .{ light, light };
            pieces.ring(c, at[0], at[1], edge, side);
        };
        pieces.ring(c, at[0], at[1], how, side);
        // from the second level on a ring has teeth
        if (k > 0) for (0..6) |j| {
            const a = how.turn * 1.6 + float(j) * tau / 6;
            if ((@sin(a + how.turn) > 0) != (side == .front)) continue;
            const root = [2]f64{
                at[0] + @cos(a) * how.r * 0.86,
                at[1] + @sin(a) * how.r * @cos(how.tilt),
            };
            const out = [2]f64{ @cos(a) * 3.6, @sin(a) * 3.6 };
            const point = [2]f64{ root[0] + out[0], root[1] + out[1] };
            if (point[1] > ground + 1) continue;
            kit.bar(c, root, point, 3.6, 1.4, &.{.ink});
            kit.bar(c, root, point, 1.8, 0.6, &.{if (newest) .snow else .sand});
        };
    }
}

/// where it hangs: out of the muzzle fast, slowing; before a jab it sinks into the fist's way,
/// the jab knocks it on and it swings back
fn hangs(s: Shot) [2]f64 {
    const u = ease.out(.cubic, @min(1, float(s.t - s.beats.born + 1) / 10));
    const near = 1 - @min(1, float(s.beats.struck -| s.t) / 7);
    const breath = @sin(float(s.t) * 0.3) * 0.8;
    const on = kit.mix(s.muzzle, .{ s.hang[0], s.hang[1] - 2 }, u);
    // it hangs over the fist's way and sinks into it before a level blow
    const over: f64 = if (s.scene.blow == .hook) 0 else 5 * (1 - near * near);
    var at = [2]f64{ on[0], on[1] - over + near * near * 2 + breath * (1 - near) };
    for (s.beats.snaps[0..closers(s.scene)], 0..) |begun, k| {
        const press = if (k == s.scene.level) begun + too_late else begun;
        const jab = s.scene.late or k + 1 < s.scene.level;
        if (jab) {
            const before = float(press -| s.t) / 6;
            const after = float(s.t -| (press + stopped)) / 6;
            const held = 1 - @min(1, @max(before, after));
            at = kit.mix(at, s.jabbed[k], held * held * (3 - 2 * held));
        }
        if (k == s.scene.level) continue;
        if (since(s.t, press + stopped)) |age| {
            const swing = @exp(-float(age) / 3.5) * @cos(float(age) * 0.75);
            at[0] += 5 * swing * @as(f64, if (jab) 1 else 0.4);
        }
    }
    return .{ @round(at[0]), @round(at[1]) };
}

/// how big it is with so many rings on: each press swells it, the last to its full size
fn size_of(s: Shot, rings: usize) f64 {
    return if (rings == s.scene.level) radius else 4.6 + 0.9 * float(rings);
}

fn hanging(c: Canvas, s: Shot, front: bool) void {
    const at = hangs(s);
    const rings = worn(s);
    const accent = accents[@max(1, rings) - 1];
    const age = s.t - s.beats.born;
    const fresh: usize = if (rings == 0) 99 else s.t - s.beats.snaps[rings - 1];
    const full = size_of(s, rings);
    const was = if (rings == 0) 1.4 else size_of(s, rings - 1);
    // hammered flat while the blow is held, then it bulges past its new size and settles
    const since_press = float(fresh);
    const bulge = if (fresh < 9) @sin(since_press * 0.9) * 1.4 * @exp(-since_press / 4) else 0;
    const grown = @min(1, if (rings == 0) float(age + 1) / 9 else since_press / 3);
    const r = was + (full - was) * ease.out(.cubic, grown) + bulge;
    const look: Look = .{ .rings = rings, .fresh = fresh, .r = r };
    if (!front) {
        if (rings == 3) pieces.gloom(c, at[0], 30) else pieces.shine(c, at[0], 14, accent[2]);
        closing(c, s, at, r, false);
        girdle(c, at, s, look, .back);
        if (rings == 3) lifted(c, at, s.t, false);
        return;
    }
    if (rings == 2) flames(c, at, r, s.t, 270, 0.5);
    const heat = @as(usize, @intFromBool(fresh < 5)) + @intFromBool(fresh < stopped);
    ball(c, at, r, if (fresh < stopped) 0.74 else 1, heat, s);
    girdle(c, at, s, look, .front);
    if (rings == 3) {
        lifted(c, at, s.t, true);
        crawling(c, at, r + 2, s.t);
    }
    closing(c, s, at, r, true);
    if (fresh < 9) pressed_on(c, at, r, fresh, accent, rings);
}

/// the sign of the press: a jaw of light that closes evenly and turns; as it touches, its four
/// claws stand on the sphere and lock
fn closing(c: Canvas, s: Shot, at: [2]f64, r: f64, front: bool) void {
    const widest = 27;
    for (0..closers(s.scene)) |k| {
        const opens = s.beats.opens[k];
        const snaps = s.beats.snaps[k];
        const gone = if (k == s.scene.level) snaps + too_late else snaps;
        if (s.t < opens or s.t >= gone) continue;
        const u = float(s.t - opens) / float(snaps - opens);
        // over the rings it wears already
        const home = r + 3 + 3.4 * float(k);
        const wide = home + (widest - home) * (1 - u);
        if ((wide < 19) != front) continue;
        jaw_rings.jaw(c, at, .{
            .r = @max(3, wide),
            .turn = std.math.pi / 4.0 + (1 - u) * 1.7,
            .birth = @min(1, float(s.t - opens + 1) / 3),
            .ripe = u,
            .ramp = accents[k],
        });
    }
}

/// a press in time: white, claws home, the blow runs out through air and grass
fn pressed_on(c: Canvas, at: [2]f64, r: f64, age: usize, ramp: [4]Color, rings: usize) void {
    if (age < stopped) {
        const long = 9 + float(rings) * 2 + float(age) * 2;
        for (0..4) |k| {
            const aim = 45 + float(k) * 90;
            const root = kit.polar(at, aim, r + 1);
            const tip = kit.polar(at, aim, r + long);
            kit.bar(c, root, tip, 6, 1, &.{ramp[0]});
            kit.bar(c, root, tip, 4, 0.8, &.{ramp[2]});
            kit.bar(c, root, kit.mix(root, tip, 0.8), 2, 0.6, &.{.snow});
        }
        form_fx.star(c, at[0] - r, at[1], 5, 11, &.{ .snow, ramp[2] });
    } else {
        // the shock: three torn bows, thin at their ends, going out and breaking up
        const go = float(age - stopped);
        const far = r + 6 + ease.out(.cubic, @min(1, (go + 1) / 6)) * (12 + float(rings) * 2);
        for (0..3) |k| {
            const middle = float(k) * tau / 3 - 0.5 + float(rings);
            var a: f64 = -0.62;
            while (a <= 0.62) : (a += 0.03) {
                const fat = (1 - @abs(a) / 0.62) * (3.4 - go * 0.5);
                var d: f64 = 0;
                while (d < fat) : (d += 0.7) {
                    const on = kit.polar(at, std.math.radiansToDegrees(middle + a), far - d);
                    const hot: Color = if (go < 3) .snow else ramp[2];
                    c.put(on[0], on[1], if (d < 0.7) ramp[1] else hot);
                }
            }
        }
    }
    kit.sparks(c, .{ at[0] + 3, at[1] }, age, rings * 7, .{
        .n = 5 + rings * 2,
        .aim = 340,
        .fan = 70,
        .speed = 3.4,
        .life = 8,
        .colors = &.{ .snow, ramp[2], ramp[1], ramp[0] },
    });
    // the grass under it lies flat and springs up again
    const flat = 8 + ease.out(.cubic, @min(1, float(age + 1) / 5)) * 12;
    for (0..9) |k| {
        const side = float(k) - 4;
        if (noise(k, rings) * 9 < float(age) - 2) continue;
        const x = at[0] + side / 4 * flat;
        const lean: f64 = if (side < 0) -3 else 3;
        c.line(x, ground + 1, x + lean, ground, &.{if (age < 3) ramp[2] else .rust});
    }
    pieces.clods(c, .{ at[0], ground - 1 }, age, rings + 3, 1.8, 3);
}

/// level 2's own: tongues of fire torn off it, against `away` degrees
fn flames(c: Canvas, at: [2]f64, r: f64, t: usize, away: f64, strength: f64) void {
    for (0..7) |k| {
        const side = float(k) - 3;
        const aim = away + side * 24;
        const wave = 0.55 + 0.45 * noise(k, t / 2);
        const long = (r * 0.7 + 7 * strength * (1 - @abs(side) / 5)) * wave;
        const root = kit.polar(at, aim, r - 1);
        const lick = kit.polar(root, away + side * 9 + 14 * @sin(float(t + k * 2) * 0.8), long);
        if (lick[1] > ground + 1) continue;
        kit.bar(c, root, lick, 5, 1, &.{.wine});
        kit.bar(c, root, kit.mix(root, lick, 0.85), 3.6, 0.8, &.{.red});
        kit.bar(c, root, kit.mix(root, lick, 0.5), 2, 0.6, &.{.orange});
        const ember = @mod(float(t) * 1.3 + float(k) * 4.3, 14);
        const off = kit.polar(lick, away + side * 7, ember);
        pieces.sliver(
            c,
            off,
            float(k) + ember * 0.4,
            2.6,
            &.{ if (ember < 7) .orange else .red, .wine },
        );
    }
}

/// level 3's own: current that crawls over it
fn crawling(c: Canvas, at: [2]f64, r: f64, t: usize) void {
    for (0..2) |k| {
        const a = noise(k, t / 2) * tau;
        const b = a + 0.9 + noise(t / 2, k);
        const from = [2]f64{ at[0] + @cos(a) * r, at[1] + @sin(a) * r };
        const to = [2]f64{ at[0] + @cos(b) * (r + 5), at[1] + @sin(b) * (r + 5) };
        if (@max(from[1], to[1]) > ground) continue;
        pieces.bolt(c, from, to, t / 2 + k * 5, 2.6, &.{ .snow, .pink });
    }
}

fn lifted(c: Canvas, at: [2]f64, t: usize, front: bool) void {
    for (0..9) |k| {
        const climb = @mod(float(t) * 0.024 + float(k) / 9, 1);
        const a = float(t) * 0.17 + float(k) * 2.4;
        if ((@sin(a) > 0) != front) continue;
        const x = at[0] + @cos(a) * (19 - climb * 6);
        pieces.clod(c, .{ x, ground - climb * 34 + @sin(a) * 3 }, k + t / 4, k % 3 == 0);
    }
}

// the way

const front_of = radius + 1;

fn half_of(foe: Foe) f64 {
    return if (foe.heavy) 7 else 9;
}

/// the sphere's place in the foe after `step` hammers
fn stuck_at(s: Shot, step: usize) [2]f64 {
    const foe = s.scene.foes[s.scene.target];
    const x = place(foe, blows_on(s.scene, s.beats, s.scene.target), s.t);
    return .{ x - half_of(foe) - 5 + float(step) * 1.6, ground - 11 };
}

/// left to itself: 3 px in the first 15 frames, then faster all the way
fn creeps(s: Shot, to: [2]f64, t: usize) [2]f64 {
    const from = s.jabbed[2];
    const far = to[0] - from[0];
    const curve = @log(far / 3) / @log(float(s.scene.flight) / 15);
    const age = @min(float(s.scene.flight), float(t -| s.beats.struck));
    const x = 3 * std.math.pow(f64, age / 15, curve);
    const y = from[1] + (to[1] - from[1]) * x / far;
    return .{ from[0] + x, y + @sin(age * 0.5) * 1.6 * (1 - age / float(s.scene.flight)) };
}

fn flown(s: Shot, t: usize) [2]f64 {
    const foe = s.scene.foes[s.scene.target];
    const to = [2]f64{ foe.x - half_of(foe) - 5, ground - 11 };
    const from = s.beats.struck + stopped;
    if (s.scene.late) return creeps(s, to, t);
    const u = @min(1, float(t -| from) / float(s.beats.touch - from));
    return kit.mix(s.hang, to, u);
}

const lanes = [3][2]f64{ .{ -3, -17 }, .{ -25, -9 }, .{ -46, -17 } };
/// the sphere stops and they fly on: over the foe, the next one lowest
const waits = [3][2]f64{ .{ -11, -21 }, .{ 9, -25 }, .{ -4, -33 } };

fn hoop_of(s: Shot, k: usize) jaw_rings.Hoop {
    const accent = accents[s.scene.level - 1];
    return .{
        .r = 9,
        .flat = 0.45,
        .lean = ([3]f64{ -0.5, 0.3, -0.15 })[k] + @sin(float(s.t) * 0.5 + float(k) * 2) * 0.12,
        .spin = float(s.t) * 0.42 + float(k),
        .toothed = k > 0,
        .bites = 3.4,
        .edge = if (s.scene.level == 1) .rust else accent[1],
    };
}

/// the bubble let go: it wobbles off with its rings on, its tail grows with its speed
fn leaves(c: Canvas, s: Shot) void {
    const age = s.t - s.beats.struck;
    const at = flown(s, s.t);
    const speed = @max(0, at[0] - flown(s, s.t -| 1)[0]);
    const accent = accents[s.scene.level - 1];
    const wobble = 1 + 0.3 * @cos(float(age) * 0.8) * @exp(-float(age) / 9);
    pieces.shine(c, at[0], 14, accent[1]);
    if (speed > 0.8) {
        flames(c, at, radius, s.t, 180, speed * 0.4);
        for ([3]f64{ 1, 0.8, 0.5 }, 0..) |part, k| {
            const tail = [2]f64{ at[0] - (6 + speed * 5) * part, at[1] - 1 };
            const wide = ([3]f64{ 12, 9, 5 })[k];
            kit.bar(c, at, tail, wide, 0.8, &.{([3]Color{ accent[0], accent[1], water[2] })[k]});
        }
    }
    const look: Look = .{ .rings = s.scene.level };
    girdle(c, at, s, look, .back);
    ball(c, at, radius, wobble, 0, s);
    girdle(c, at, s, look, .front);
}

fn flying(c: Canvas, s: Shot) void {
    const age = s.t - s.beats.struck;
    const level = s.scene.level;
    const accent = accents[level - 1];
    if (s.scene.late) return leaves(c, s);
    if (age < stopped) {
        // flat on the fist, the rings still round it
        girdle(c, s.hang, s, .{ .rings = level }, .back);
        ball(c, s.hang, radius, struck_blow.dents(s.scene.blow), 1, s);
        girdle(c, s.hang, s, .{ .rings = level }, .front);
        return;
    }
    const at = flown(s, s.t);
    const speed = at[0] - flown(s, s.t - 1)[0];
    const opened = ease.out(.cubic, @min(1, float(age - stopped + 1) / 4));
    kit.glow(c, at[0], 22, accent[2]);
    // the tail: a dark skin, blue light, the level's own matter torn off it
    const long = @min(at[0] - s.hang[0] + 8, 14 + speed * 2.4);
    if (level == 2) flames(c, at, radius, s.t, 180, 1.4 + speed * 0.1);
    for ([4]f64{ 1, 0.86, 0.66, 0.4 }, 0..) |part, k| {
        const wide = ([4]f64{ 14, 11, 7.5, 4 })[k];
        const tone = ([4]Color{ accent[0], accent[1], water[2], water[3] })[k];
        const waver: f64 = if (s.t % 2 == 0) 1 else 0.88;
        kit.bar(c, at, .{ at[0] - long * part * waver, at[1] - 1 }, wide, 0.8, &.{tone});
    }
    if (level == 1) for (0..5) |k| {
        const back = 9 + @mod(float(s.t) * 3 + float(k) * 7, 26);
        if (at[0] - back < s.hang[0]) continue;
        const y = at[1] + pieces.jitter(k, 5) * 8;
        c.line(at[0] - back - 5, y, at[0] - back, y, &.{if (k % 2 == 0) .snow else .sky});
    };
    for (0..level) |j| {
        const k = level - 1 - j;
        const x = at[0] + lanes[k][0] * opened;
        const on = [2]f64{ @max(x, s.hang[0] + 4), at[1] + lanes[k][1] * opened };
        const drag = @min(9, speed);
        for ([2]f64{ -4, 4 }) |y| c.line(
            on[0] - 5 - drag,
            on[1] + y,
            on[0] - 4,
            on[1] + y,
            &.{accent[1]},
        );
        jaw_rings.hoop(c, on, hoop_of(s, k));
        if (level == 3 and (s.t / 2 + k) % 2 == 0) pieces.bolt(
            c,
            at,
            on,
            s.t / 2 + k * 7,
            3,
            &.{ .snow, .pink },
        );
    }
    ball(c, at, radius, 1, 0, s);
    const press = @min(1.1, speed / 7);
    var a: f64 = -press;
    while (a <= press) : (a += 0.1) c.put(at[0] + @cos(a) * 9.5, at[1] + @sin(a) * 9.5, .snow);
    if (level == 3) crawling(c, at, radius + 2, s.t);
}

const upright = -1.35;
const whole = 2;

/// in the foe: a ring at a time comes down on it like jaws, presses it smaller, deeper, hotter
fn hammered(c: Canvas, s: Shot, front: bool) void {
    const level = s.scene.level;
    const accent = accents[level - 1];
    var step: usize = 0;
    while (step < level and s.t >= s.beats.slams[step]) step += 1;
    const begun = if (step == 0) s.beats.touch else s.beats.slams[step - 1];
    const next = if (step < level) s.beats.slams[step] else s.beats.burst;
    const age = s.t - begun;
    const left = next - s.t;
    const at = stuck_at(s, step);
    const swell: f64 = if (step == level) @max(0, 5 - float(left)) * 1.2 else 0;
    const shut = step > 0 and age < whole;
    var closed = hoop_of(s, step -| 1);
    closed.lean = upright;
    closed.toothed = true;
    closed.bites = 3;
    closed.hot = age == 0;
    closed.r = if (age == 0) 10 else 9;
    if (!front) {
        kit.glow(c, at[0], 14 + float(step) * 4, accent[2]);
        furrow(c, s, at[0]);
        if (shut) jaw_rings.hoop(c, at, closed);
        return;
    }
    const glows: usize = if (step == level) 2 else 1;
    const heat: usize = if (step == 0) 0 else glows;
    const r = radius - float(step) * 0.9 + swell;
    const squeezed: f64 = if (age < 2) 0.78 else 1;
    if (level == 2 and step > 0) flames(c, at, r, s.t, 235, 0.5 + float(step) * 0.3);
    if (swell > 0) for (0..7) |k| {
        const aim = 95 + float(k) * 32;
        const reach = r + 3 + swell * (if (k % 2 == 0) @as(f64, 1.4) else 0.7);
        kit.bar(c, at, kit.polar(at, aim, reach), 5, 0.8, &.{accent[1 + k % 2]});
    };
    ball(c, at, r, squeezed, heat, s);
    if (level == 3 and step > 0) crawling(c, at, r + 2, s.t);
    if (shut) {
        closed.near = true;
        jaw_rings.hoop(c, at, closed);
    }
    if (step == 0 and age < 2) form_fx.star(
        c,
        at[0] + radius,
        at[1],
        6,
        13,
        &.{ .snow, accent[2] },
    );
    if (step > 0) {
        kit.sparks(c, .{ at[0] - 9, at[1] }, age, step * 5 + 2, .{
            .n = 6,
            .aim = 200,
            .fan = 65,
            .speed = 4,
            .life = 7,
            .colors = &.{ .snow, accent[2], accent[1], accent[0] },
        });
        // what the blow presses out of the foe behind
        if (age < 5) for (0..3) |k| {
            const lean = -38 + float(k) * 26;
            const from = kit.polar(.{ at[0] + 24, at[1] }, lean, 4 + float(age) * 2.6);
            const to = kit.polar(from, lean, 7 - float(age));
            c.line(
                from[0],
                from[1],
                to[0],
                to[1],
                &.{ if (age < 2) .snow else accent[2], accent[1] },
            );
        };
    }
    // the ones that wait, high and low behind it, and the one that comes down
    for (step..level) |k| {
        var how = hoop_of(s, k);
        const was = if (step == 0) lanes[k] else waits[k + 1 - step];
        const now = kit.mix(was, waits[k - step], @min(1, float(age + 1) / 5));
        const hold = [2]f64{ at[0] + now[0], at[1] + now[1] };
        if (k > step or left > 3) {
            jaw_rings.hoop(c, hold, how);
            continue;
        }
        const u = 1 - float(left - 1) / 3;
        how.lean = upright;
        how.r = 11;
        const pull = [2]f64{ at[0] - 26, at[1] - 9 };
        const on = kit.bend(hold, pull, .{ at[0] - 5, at[1] }, u * u);
        for ([3]f64{ -7, 0, 7 }) |y| {
            c.line(on[0] - 13, on[1] + y - 2, on[0] - 4, on[1] + y, &.{accent[2]});
        }
        jaw_rings.hoop(c, on, how);
    }
}

fn furrow(c: Canvas, s: Shot, to: f64) void {
    const foe = s.scene.foes[s.scene.target];
    const over = float(s.t -| s.beats.burst) / 34;
    var x = foe.x - 6;
    while (x < to + 8) : (x += 1) {
        const seed: usize = @intFromFloat(x);
        if (noise(seed / 2, 8) + 0.3 < over) continue;
        c.put(x, ground, .wine);
        c.put(x, ground + 1, if (noise(seed, 3) > 0.4) .rust else .wine);
    }
}

// the end

const Blade = struct { lean: f64, size: f64 };
const blades = [3][]const Blade{
    &.{ .{ .lean = -3, .size = 4.2 }, .{ .lean = 232, .size = 4.2 } },
    &.{
        .{ .lean = -3, .size = 4.6 },  .{ .lean = -36, .size = 4.6 },
        .{ .lean = 214, .size = 4.6 }, .{ .lean = 246, .size = 4.6 },
    },
    &.{ .{ .lean = -8, .size = 6.6 }, .{ .lean = 278, .size = 3.4 }, .{ .lean = 207, .size = 5 } },
};

fn bursting(c: Canvas, s: Shot, at: [2]f64, behind: bool) void {
    const age = s.t - s.beats.burst;
    const level = s.scene.level;
    const accent = accents[level - 1];
    if (behind) {
        if (age < 10) kit.glow(c, at[0], 34 * (1 - float(age) / 11), accent[2]);
        furrow(c, s, at[0]);
        dish(c, at[0] + 5, age, accent[2]);
        return;
    }
    const colors = [_]Color{ .snow, accent[2], accent[1], accent[0] };
    if (age < 8) kit.burst(c, at, age, level * 5 + 4, 19 + float(level) * 2, &colors);
    switch (level) {
        // clean steel light: long splinters
        1 => if (age < 12) for (0..9) |k| {
            const aim = 150 + float(k) * 30;
            const go = ease.out(.cubic, float(age + 1) / 12);
            const from = kit.polar(at, aim, 10 + go * (20 + 14 * noise(k, 9)));
            const long = (if (k % 3 == 0) @as(f64, 10) else 6) * (1 - go * 0.7);
            const to = kit.polar(from, aim, long);
            if (to[1] < ground) c.line(
                from[0],
                from[1],
                to[0],
                to[1],
                &.{ if (age < 6) .snow else .sky, .blue },
            );
        },
        2 => embers(c, at, age),
        else => tree(c, s, at, age),
    }
    pieces.clods(c, .{ at[0] + 4, ground - 1 }, age, 5 + level, 3.2, 3);
    if (age > 2) for (0..2) |k| {
        const side: f64 = if (k == 0) -1 else 1;
        kit.puff(c, at[0] + side * (8 + float(age) * 0.7), ground - 2, 3, age - 3, 16, k + 5);
    };
    for (blades[level - 1], 0..) |blade, k| {
        jaw_rings.blade(c, at, blade.lean, age -| k / 2, blade.size, accent);
    }
}

fn dish(c: Canvas, x: f64, age: usize, light: Color) void {
    var d: f64 = -13;
    while (d <= 13) : (d += 1) {
        const w = 1 - @abs(d) / 13;
        const seed: usize = @intFromFloat(d + 13);
        if (noise(seed, 7) + w * 0.7 < float(age) / 30) continue;
        c.put(x + d, ground, if (age < 8 and w > 0.35) light else .wine);
        if (w > 0.35) c.put(x + d, ground + 1, .wine);
    }
}

/// level 2: burning crumbs on arcs, each with its tail, small fires where they come down
fn embers(c: Canvas, at: [2]f64, age: usize) void {
    if (age > 38) return;
    for (0..9) |k| {
        const angle = -2.8 + 2.5 * noise(k, 21);
        const speed = 2.6 + 2.6 * noise(3, k);
        const go = pieces.flung(at, angle, speed, 0.26, float(age));
        if (go.lies) {
            if (age > 22 + k * 2) continue;
            const tall = 2 + 3 * noise(k, age / 2);
            kit.bar(c, .{ go.at[0], ground }, .{ go.at[0] + 0.5, ground - tall }, 3, 0.8, &.{.red});
            c.put(go.at[0], ground - 1, .sand);
            c.put(go.at[0], ground, .orange);
            continue;
        }
        const was = pieces.flung(at, angle, speed, 0.26, float(age) - 1.8);
        kit.bar(c, go.at, was.at, 2.6, 0.8, &.{ .orange, .red });
        c.put(go.at[0], go.at[1], .snow);
    }
    if (age > 1) for (0..3) |k| curl(c, .{ at[0] - 11 + float(k) * 6, ground - 3 }, age - 2, k);
}

/// a strand of dark red smoke out of the hole: it climbs, bends over, thins from below
fn curl(c: Canvas, from: [2]f64, age: usize, k: usize) void {
    const life: f64 = 11;
    const high = 17 + 5 * noise(k, 61);
    const head = float(age) / life * 1.5;
    for ([2]Color{ .wine, .rust }, 0..) |tone, pass| {
        var u: f64 = @max(0, head - 0.5);
        while (u < @min(1, head)) : (u += 0.03) {
            const wide = (1.2 + 2 * u) * (1.1 - float(age) / life);
            const x = from[0] + @sin(u * 5 + float(k) * 2 + float(age) * 0.12) * (1 + 3 * u);
            const lit = float(pass);
            c.disc(x - lit * 0.7, from[1] - u * high - lit * 0.7, wide - lit, tone, 1);
        }
    }
}

/// level 3: a tree of lightning out of the ground, its boughs reach every foe
fn tree(c: Canvas, s: Shot, at: [2]f64, age: usize) void {
    if (age > 1 and age < 10) for (0..3) |k| {
        const aim = 270 + (float(k) - 1) * 34;
        const tall: f64 = if (k == 1) 50 else 38;
        const eaten = float(age -| 5) / 5;
        const bright: []const Color = if (age < 6) &.{ .snow, .peach } else &.{ .pink, .purple };
        pieces.bolt(
            c,
            kit.polar(at, aim, tall * eaten),
            kit.polar(at, aim, tall),
            k + age / 2,
            5,
            bright,
        );
    };
    for (s.scene.foes, 0..) |foe, index| if (index != s.scene.target and age > 2 and age < 9) {
        const x = place(foe, blows_on(s.scene, s.beats, index), s.t);
        const on = [2]f64{ x, ground - 9 };
        pieces.bolt(
            c,
            at,
            on,
            index * 7 + age / 2,
            6,
            if (age < 6) &.{ .snow, .pink } else &.{ .pink, .purple },
        );
        pieces.crackle(c, on, age, 2, &.{ .snow, .pink });
    };
    if (age > 5 and age < 26) for (0..5) |k| {
        const go = ease.out(.cubic, @min(1, float(age - 2) / 16));
        const far = 5 + go * (8 + 13 * noise(k, 15));
        const on = kit.polar(at, -180 * noise(k, 14), far);
        const spent = 0.3 + float(age) / 34 + 0.2 * noise(k, 2);
        pieces.puff(
            c,
            on[0],
            on[1] - float(age) * 0.3,
            2.4 + 2 * noise(k, 16),
            spent,
            .{ .pink, .purple, .navy },
        );
    };
    if (age < 26) pieces.crackle(
        c,
        .{ at[0] + 4, ground - 5 },
        age,
        if (age < 14) 2 else 1,
        &.{ .peach, .purple },
    );
}

pub fn shown(comptime which: usize) fn (Cast, []Canvas) anyerror!void {
    return struct {
        fn draw(cast: Cast, out: []Canvas) !void {
            const scene = scenes[which];
            const poses = cyborg_ideas.plan(scene.start, scene.keys);
            const beats: Beats = .of(scene);
            const muzzle = cast.mark("fist", poses[beats.born]);
            const fist = cast.mark("fist", poses[beats.struck + 3]);
            const off = struck_blow.hangs_off(scene.blow);
            var jabbed: [3][2]f64 = @splat(.{ 0, 0 });
            // his bare fist, not the great one of the last blow
            const jab_off = [2]f64{ 10, 0 };
            for (0..closers(scene)) |k| {
                const pressed = beats.snaps[k] + @as(usize, if (k == scene.level) too_late else 0);
                const knuckles = cast.mark("fist", poses[pressed + 1]);
                jabbed[k] = .{ knuckles[0] + jab_off[0], knuckles[1] + jab_off[1] };
            }
            const struck_at = [2]f64{ fist[0] + off[0], fist[1] + off[1] };
            const hang = if (scene.late) jabbed[2] else struck_at;
            for (out, 0..) |c, t| try frame(c, .{
                .scene = scene,
                .beats = beats,
                .cast = cast,
                .muzzle = .{ muzzle[0] + 4, @min(muzzle[1], ground - 10) },
                .hang = hang,
                .jabbed = jabbed,
                .t = t,
            }, poses[t]);
        }
    }.draw;
}

fn frame(c: Canvas, s: Shot, pose: cyborg_ideas.Pose) !void {
    const b = s.beats;
    const t = s.t;
    const hung = t >= b.born and t < b.struck;
    const inside = t >= b.touch and t < b.burst;
    const at = if (t >= b.burst) stuck_at(.{
        .scene = s.scene,
        .beats = b,
        .cast = s.cast,
        .muzzle = s.muzzle,
        .hang = s.hang,
        .jabbed = s.jabbed,
        .t = b.burst - 1,
    }, s.scene.level) else s.hang;
    if (hung) hanging(c, s, false);
    if (inside) hammered(c, s, false);
    if (t >= b.burst) bursting(c, s, at, true);
    const target = s.scene.foes[s.scene.target];
    if (target.heavy) for (b.slams[0..s.scene.level], 0..) |slam, k| if (since(t, slam)) |age| {
        const heel = place(target, blows_on(s.scene, b, s.scene.target), @min(t, slam + 3));
        shoved_giant.heel(c, heel, age, k);
    };
    for (0..s.scene.foes.len) |index| try draw_foe(c, s, index);
    const load: pieces.Charge = .{ .power = power(s) };
    const after = since(t, b.struck);
    if (after == null or after.? > stopped) pieces.ion_back(c, s.cast, pose, t, load);
    const fist = s.cast.mark("fist", pose);
    if (!s.scene.late and t >= b.winds and t < b.struck and t % 4 < 3) {
        const near = hangs(s);
        pieces.bolt(c, fist, .{ near[0] - 5, near[1] }, t / 2, 3, &.{ .peach, .purple });
    }
    cyborg_ideas.body(c, s.cast, pose, pieces.tint(s.cast, pose, load));
    if (hung) hanging(c, s, true);
    if (since(t, b.born)) |age| if (age < 3) {
        const size = 7 - float(age) * 2;
        form_fx.star(c, s.muzzle[0], s.muzzle[1], size, size - 2, &.{ .snow, .sky });
    };
    if (s.scene.late) {
        if (after) |age| jaw_rings.slipped(c, s.hang, age);
        if (after != null and t < b.touch) flying(c, s);
    } else if (after) |age| {
        const accent = accents[s.scene.level - 1];
        struck_blow.smear(c, s.scene.blow, pose.x, fist, age, accent);
        if (t < b.touch) flying(c, s);
        struck_blow.lands(c, s.scene.blow, s.hang, age, accent);
        if (age < 15) for (0..3) |k| {
            const back = 4 + float(k) * 3 + float(age) * 0.6;
            pieces.puff(
                c,
                pose.x - back,
                ground - 1 - float(k),
                2.6 - float(k) * 0.4,
                float(age) / 15,
                pieces.earth,
            );
        };
    }
    if (inside) hammered(c, s, true);
    for (b.slams[0..s.scene.level], 0..) |slam, k| if (since(t, slam + whole)) |age| {
        var then = s;
        then.t = slam + whole;
        jaw_rings.snapped(c, stuck_at(then, k + 1), age);
    };
    if (t >= b.burst) bursting(c, s, at, false);
    if (!s.scene.late) if (after) |age| {
        if (age < struck_blow.fist_lit) return struck_blow.fist(c, s.scene.blow, fist, age);
    };
    pieces.ion_front(c, s.cast, pose, t, load);
}

/// the light in his fist: drawn up for the blow, lit again with every ring it calls down
fn power(s: Shot) f64 {
    const b = s.beats;
    for (b.snaps[0..s.scene.level]) |at| {
        if (s.t < b.winds and s.t + 5 >= at and s.t < at + 7) {
            return if (s.t < at) 0.5 else 1 - float(s.t - at) / 8;
        }
    }
    if (s.scene.late) return 0;
    if (s.t < b.winds or s.t > b.burst + 10) return 0;
    if (s.t < b.struck) return @min(1, float(s.t - b.winds + 1) / 4);
    if (s.t < b.touch) return @max(0.35, 1 - float(s.t - b.struck) / 12);
    if (s.t >= b.burst) return 1 - float(s.t - b.burst) / 10;
    var last = b.touch;
    for (b.slams[0..s.scene.level]) |at| if (s.t >= at) {
        last = at;
    };
    return @max(0.4, 1 - float(s.t - last) / 8);
}
