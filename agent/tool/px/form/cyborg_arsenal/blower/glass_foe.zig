//! who the glass meets: a crab under its coat, thrown, striking; a banger that is never held

const std = @import("std");
const palette = @import("palette");
const ease = @import("engine:ease.zig");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const kit = @import("../kit.zig");
const glass = @import("glass.zig");
const gilding = @import("gilding.zig");

const Color = kit.Color;
const float = kit.float;
const since = kit.since;
const ground = kit.ground;
const Scene = glass.Scene;

pub const Hit = struct { at: usize, push: f64 = 4, up: f64 = 0, over: f64 = 7 };

pub const Foe = struct {
    x: f64,
    // held up from below
    lift: f64 = 0,
    // walks in from this far to the right, below 0 from the left, from the frame `start` on
    from: f64 = 0,
    start: usize = 0,
    hits: []const Hit = &.{},
    dies: ?usize = null,
    // stands still in glass from the first to the second frame
    held: [2]usize = .{ 999, 999 },
};

pub const Seen = struct { x: f64, mob: kit.Mob };

const walk_in = 22;

pub fn seen(foe: Foe, t: usize) Seen {
    var out: Seen = .{ .x = foe.x, .mob = .{} };
    out.mob.flip = foe.from >= 0;
    out.mob.lift = foe.lift;
    if (foe.from != 0 and t < foe.start + walk_in) {
        out.x += foe.from * (1 - float(t -| foe.start) / walk_in);
        out.mob.walk = t / 3;
    }
    if (t >= foe.held[0] and t < foe.held[1]) out.mob.hurt = 0;
    for (foe.hits) |hit| if (since(t, hit.at)) |age| {
        const air = 2 * hit.up / 0.4;
        const now = float(age);
        if (hit.up > 0) {
            out.x += hit.push * @min(1, now / (air * 1.3));
            const again = @max(0, now - air);
            out.mob.lift += kit.toss(now, hit.up, 0.4) + kit.toss(again, hit.up * 0.34, 0.4);
        } else out.x += hit.push * ease.out(.cubic, @min(1, (now + 1) / hit.over));
        if (now < 9 or now < air) out.mob.hurt = age / 3 % 3;
        out.mob.flash = age < 1;
    };
    return out;
}

/// drawn, or flying apart once dead; its x
pub fn crab(s: Scene, foe: Foe) !f64 {
    const now = seen(foe, s.t);
    if (s.t < foe.start) return now.x;
    const dying = since(s.t, foe.dies orelse 999);
    if (dying != null and dying.? > 1) {
        const age = dying.? - 2;
        fall_apart(s, .{ now.x, ground - 7 - now.mob.lift }, age);
    } else {
        var mob = now.mob;
        if (dying != null) mob.flash = true;
        try kit.crab(s.c, s.cast, s.t, now.x, mob);
    }
    return now.x;
}

pub const Within = struct { at: [2]f64, r: f64 };

/// a crab carried round in a rolling ball: turned about its middle, which lies at `at`
pub fn tumbled(s: Scene, at: [2]f64, turn: f64, within: Within) !void {
    try kit.crab(s.layer, s.cast, 0, 88, .{ .hurt = 1, .lift = 16, .floor_shade = false });
    const middle = [2]f64{ 88, ground - 24 };
    const span = 14;
    var dy: f64 = -span;
    while (dy <= span) : (dy += 1) {
        var dx: f64 = -span;
        while (dx <= span) : (dx += 1) {
            const from = [2]f64{
                middle[0] + dx * @cos(turn) + dy * @sin(turn),
                middle[1] + dy * @cos(turn) - dx * @sin(turn),
            };
            const index = s.layer.index_at(from[0], from[1]) orelse continue;
            const p = [2]f64{ @round(at[0]) + dx, @round(at[1]) + dy };
            const far = std.math.hypot(p[0] - within.at[0], p[1] - within.at[1]);
            if (index == 0 or far >= within.r or p[1] > ground + 1) continue;
            s.c.put_raw(p[0], p[1], index);
        }
    }
    @memset(s.layer.px, 0);
}

// its plates go four ways, dust where it stood
fn fall_apart(s: Scene, at: [2]f64, age: usize) void {
    kit.puff(s.c, at[0] - 2, ground - 4, 5, age, 13, 5);
    kit.puff(s.c, at[0] + 6, ground - 2, 3, age, 11, 9);
    kit.clods(s.c, at, age, 11, .{
        .n = 7,
        .up = 3,
        .out = 1.9,
        .colors = &.{ .orange, .blue, .rust, .navy },
        .rest = 8,
    });
}

pub const Coat = struct { layers: f64, heat: f64, cracked: f64 = 0 };

/// a crab under glass: a wall round its shape, thicker a layer, light caught along the back
pub fn coated(s: Scene, now: Seen, coat: Coat) !void {
    const ramp = glass.ramp_of(coat.heat);
    var mob = now.mob;
    mob.floor_shade = false;
    form_fx.shade(s.c, now.x, ground + 1, 8);
    try kit.crab(s.layer, s.cast, s.t, now.x, mob);
    const shell = s.layer;
    const top = ground - 27 - mob.lift;
    const x0: usize = @intFromFloat(@max(0, now.x - 22));
    const y0: usize = @intFromFloat(@max(0, top));
    for (y0..@min(shell.h, y0 + 31)) |y| for (x0..@min(shell.w, x0 + 45)) |x| {
        const inside = shell.px[y * shell.w + x];
        const facing: f64 = if (mob.flip) -1 else 1;
        const back = back_light(.{ (float(x) - now.x) * facing, float(y) - ground + mob.lift });
        if (inside != 0) {
            const lit = back and coat.heat < 0.55;
            const shown: Color = @fromBackingInt(@as(u4, @intCast(inside)));
            const wet = shown != .ink and shown != .snow and shown != .navy and
                Canvas.keep_at(float(x), float(y), 0.2 + 0.16 * coat.layers);
            if (lit) {
                s.c.set(x, y, ramp[0]);
            } else if (coat.heat <= 0.15) {
                s.c.set(x, y, palette.cold[inside]);
            } else s.c.set(x, y, if (wet) ramp[2] else shown);
            continue;
        }
        const lump = 0.9 * form_fx.noise(x / 3, 5) + if (y > 50) @as(f64, 0.6) else 0;
        const thick = 0.6 + coat.layers + lump;
        if (dripping(shell, x, y, coat.layers)) {
            s.c.set(x, y, ramp[if (x % 2 == 0) 1 else 2]);
            continue;
        }
        const near = nearest(shell, x, y, thick) orelse continue;
        if (float(y) > ground + 1) continue;
        const low = near.dx + near.dy < 0;
        const brim = near.far > thick - 0.9;
        const above: usize = if (near.dy > 0.5) 0 else 1;
        const wall: usize = if (low) 2 else above;
        const veins = gilding.threads(s.level, coat.heat);
        const vein = (x * 2 + y * 3) / 7 % 4;
        const gilt = brim and coat.heat <= 0.55 and vein < veins.len;
        s.c.set(x, y, if (gilt) veins[vein] else ramp[if (brim) 3 else wall]);
    };
    @memset(shell.px, 0);
    if (coat.cracked > 0) {
        const from = [2]f64{ now.x - 13, ground - 9 - mob.lift };
        glass.cracks(s.c, from, coat.cracked, 24, 3);
    }
}

// one bent light along the round of the back, broken once
fn back_light(at: [2]f64) bool {
    const p = [2]f64{ (at[0] + 2) / 10, (at[1] + 5) / 9.5 };
    const far = std.math.hypot(p[0], p[1]);
    const degrees = std.math.radiansToDegrees(std.math.atan2(p[1], p[0]));
    if (far < 0.62 or far > 0.8) return false;
    return degrees > -160 and degrees < -88 or degrees > -74 and degrees < -58;
}

// the glass runs down and stands off the rim in drops
fn dripping(shell: Canvas, x: usize, y: usize, layers: f64) bool {
    if (float(y) > ground or x % 5 > 1) return false;
    const long: usize = @intFromFloat(@round((1 + layers) * (0.6 + form_fx.noise(x / 5, 3))));
    for (1..long + 1) |up| if (shell.px[(y -| up) * shell.w + x] != 0) return true;
    return false;
}

/// the coat springs off what it held: the wall in pieces, the crab seen between them
pub fn husk(s: Scene, now: Seen, layers: f64, age: usize) !void {
    if (age > 5) return;
    var mob = now.mob;
    mob.floor_shade = false;
    mob.flash = false;
    try kit.crab(s.layer, s.cast, s.t, now.x, mob);
    const heart = [2]f64{ now.x, ground - 8 - mob.lift };
    var wall: [1200]struct { at: [2]f64, sector: usize, rim: bool } = undefined;
    var n: usize = 0;
    const thick = 1.6 + layers;
    const x0: usize = @intFromFloat(@max(0, now.x - 22));
    const y0: usize = @intFromFloat(@max(0, heart[1] - 19));
    for (y0..@min(s.layer.h, y0 + 32)) |y| for (x0..@min(s.layer.w, x0 + 45)) |x| {
        if (s.layer.px[y * s.layer.w + x] != 0 or n == wall.len) continue;
        const near = nearest(s.layer, x, y, thick) orelse continue;
        const at = [2]f64{ float(x), float(y) };
        const around = std.math.atan2(at[1] - heart[1], at[0] - heart[0]);
        const turn = @mod(std.math.radiansToDegrees(around) + 360, 360) / sector_span;
        const gap = 0.05 + 0.05 * float(age);
        if (turn - @floor(turn) < gap) continue;
        wall[n] = .{ .at = at, .sector = @intFromFloat(turn), .rim = near.far > thick - 1.2 };
        n += 1;
    };
    @memset(s.layer.px, 0);
    for (wall[0..n]) |piece| {
        if (age > 3 and piece.sector % 2 == age % 2) continue;
        const far = (1.5 + 2.4 * float(age)) * (0.7 + 0.6 * form_fx.noise(piece.sector, 9));
        const out = kit.polar(.{ 0, 0 }, (float(piece.sector) + 0.5) * sector_span, far);
        const veins = gilding.threads(s.level, 0);
        const own = if (veins.len > 0) veins[piece.sector % veins.len] else .sky;
        const tone: Color = if (piece.sector % 3 == 0 or age == 0) .snow else own;
        s.layer.put(@round(piece.at[0] + out[0]), @round(piece.at[1] + out[1]), if (piece.rim)
            tone
        else
            .blue);
    }
    kit.lay(s.c, s.layer, .navy, ground + 2);
}

const sector_span = 40;

const Near = struct { far: f64, dx: f64, dy: f64 };

fn nearest(shell: Canvas, x: usize, y: usize, within: f64) ?Near {
    var best: ?Near = null;
    const span: usize = @intFromFloat(@ceil(within));
    for (y -| span..@min(shell.h, y + span + 1)) |j| {
        for (x -| span..@min(shell.w, x + span + 1)) |i| {
            if (shell.px[j * shell.w + i] == 0) continue;
            const dx = float(i) - float(x);
            const dy = float(j) - float(y);
            const far = std.math.hypot(dx, dy);
            if (far > within or (best != null and best.?.far <= far)) continue;
            best = .{ .far = far, .dx = dx, .dy = dy };
        }
    }
    return best;
}

const down_for = 24;

// it goes down on its knees at once, stays there, and gets up slowly
fn knelt(age: usize) f64 {
    const now = float(age);
    if (now < 4) return 5 * ease.out(.cubic, (now + 1) / 4);
    return 5 * (1 - ease.out(.cubic, std.math.clamp((now - down_for + 9) / 9, 0, 1)));
}

const bow_turn = 0.8;

// it gives, hangs a moment on its horn's weight, then goes down hard
fn fallen(age: usize) f64 {
    const now = float(age);
    if (now < 4) return 0.3 * ease.out(.cubic, (now + 1) / 4);
    const u = @min(1, (now - 3) / 5);
    return 0.3 + 0.7 * u * u;
}

pub const Bang = struct {
    at: usize,
    push: f64 = 3,
    // bumped or struck by steel: it only gives a little
    soft: bool = false,
    // off its feet for a while
    kneels: bool = true,
    // it goes over forward, its horn in the ground, and stays there
    bows: bool = false,
};

/// a banger struck by glass: nothing holds it, splinters stick in its shell, it goes down on its
/// knees and gets up again
pub fn heavy(s: Scene, from: f64, struck: []const Bang, start: usize) !f64 {
    const at = heavy_at(from, s.t, struck, start);
    if (s.t >= start) try heavy_stands(s, at, struck, s.t < start + strolls, null);
    return at;
}

/// the same at a place of its own, a plate of glass on its front where the lash hit it
pub fn heavy_stands(
    s: Scene,
    at: f64,
    struck: []const Bang,
    walks: bool,
    plate: ?Coat,
) !void {
    var how: kit.Heavy = .{ .walks = walks };
    var low: f64 = 0;
    var stuck: usize = 0;
    var over: f64 = 0;
    for (struck) |hit| if (since(s.t, hit.at)) |age| {
        how.walks = walks and age > 8;
        how.flash = age < 1;
        if (hit.soft) continue;
        low = if (hit.kneels and age < down_for) knelt(age) else 0;
        if (hit.bows) {
            low = 6 * fallen(age);
            over = bow_turn * fallen(age);
        }
        const reels = !hit.kneels and age < 9;
        how.hurt = if (low > 1 or reels) @min(age / 3, 1) else null;
        stuck += 1;
    };
    try kit.banger(s.layer, s.cast, s.t, at, how);
    var front: [plate_rows]?f64 = @splat(null);
    for (&front, 0..) |*edge, row| edge.* = for (0..s.layer.w) |x| {
        if (s.layer.px[(plate_top + row) * s.layer.w + x] != 0) break float(x);
    } else null;
    if (over > 0) bow(s, at, low, over) else kneel(s, at, low);
    for (0..@min(stuck * 3, spines.len)) |k| {
        const upright = [2]f64{ @round(at) + spines[k][0], ground - spines[k][1] };
        const root = bowed(upright, at, low, over);
        const end = kit.polar(root, spines[k][2] - std.math.radiansToDegrees(over), 6);
        if (@max(root[1], end[1]) > ground) continue;
        s.c.line(root[0], root[1] + 1, end[0], end[1] + 1, &.{.navy});
        s.c.line(root[0], root[1], end[0], end[1], &.{ .snow, .sky });
    }
    if (plate) |coat| slab(s, front, coat);
}

// under its horn, down to its feet
const plate_top = 38;
const plate_rows = 17;

// the glass set where it hit: a slab on its front, thick in the middle, running down in drops
fn slab(s: Scene, front: [plate_rows]?f64, coat: Coat) void {
    const ramp = glass.ramp_of(coat.heat);
    const veins = gilding.threads(s.level, coat.heat);
    var edge: f64 = front[plate_rows / 2] orelse return;
    for (0..plate_rows) |row| if (front[row]) |x| {
        edge = @min(edge, x);
    };
    for (0..plate_rows) |row| {
        const across = float(row) / (plate_rows - 1) * 2 - 1;
        const bulge = @sqrt(@max(0, 1 - across * across));
        const thick = (2.2 + 2.4 * coat.layers) * bulge + kit.noise(row / 3, 7);
        const y = float(plate_top + row);
        const back = edge + 6 - 2 * across * across;
        var x = back - thick - 3;
        while (x < back) : (x += 1) {
            const into = x - (back - thick - 3);
            const deep: usize = if (into < thick * 0.7 + 1) 1 else 2;
            const wall = if (into < 2) 0 else deep;
            s.layer.put(x, y, ramp[wall]);
            const seam = @mod(y * 1.6 + x, 9);
            if (veins.len > 0 and seam < 1.3 and into > 1) s.layer.put(x, y, veins[0]);
        }
    }
    for ([2]f64{ 1, 5 }, 0..) |off, k| {
        const long = 2 + coat.layers * (1 + float(k));
        const top = [2]f64{ edge + off, plate_top + plate_rows - 2 };
        kit.bar(s.layer, top, .{ top[0], top[1] + long }, 2, 1.4, &.{ ramp[1], ramp[2] });
    }
    kit.lay(s.c, s.layer, ramp[3], ground + 1);
    if (coat.cracked > 0) glass.cracks(s.c, .{ edge - 3, ground - 13 }, coat.cracked, 16, 3);
}

const strolls = 26;

/// where it stands now
pub fn heavy_at(from: f64, t: usize, struck: []const Bang, start: usize) f64 {
    var at = from + 40 * (1 - @min(1, float(t -| start) / strolls));
    for (struck) |hit| if (since(t, hit.at)) |age| {
        at += hit.push * ease.out(.cubic, @min(1, float(age + 1) / 6));
    };
    return at;
}

// where the splinters stick: across from its middle, up from the ground, their angle
const spines = [_][3]f64{
    .{ -3, 13, -168 }, .{ 0, 19, -122 },  .{ -4, 8, 160 },
    .{ 4, 21, -64 },   .{ -2, 16, -146 }, .{ -5, 11, 178 },
};

// the layer's body `low` px nearer the ground, its shins folded away under it
fn kneel(s: Scene, at: f64, low: f64) void {
    const down: usize = @intFromFloat(@round(low));
    const feet: usize = @intFromFloat(ground - 3);
    for (0..s.c.h) |y| for (0..s.c.w) |x| {
        const index = s.layer.px[y * s.c.w + x];
        if (index == 0) continue;
        const row = if (y > feet) y else y + down;
        if (y <= feet and row > feet) continue;
        s.c.px[row * s.c.w + x] = index;
    };
    @memset(s.layer.px, 0);
    if (down > 2) form_fx.oval(s.c, at, ground + 1, 9, 1, .navy, 0.5);
}

// a spot of its body as it stands, once it leans forward about its hip
fn bowed(p: [2]f64, at: f64, low: f64, over: f64) [2]f64 {
    const hip = [2]f64{ @round(at) + 3, ground - 6 };
    const from = [2]f64{ p[0] - hip[0], p[1] - hip[1] };
    return .{
        hip[0] + from[0] * @cos(over) + from[1] * @sin(over),
        hip[1] + from[1] * @cos(over) - from[0] * @sin(over) + low,
    };
}

// the layer's body leaned over its standing feet
fn bow(s: Scene, at: f64, low: f64, over: f64) void {
    const hip = [2]f64{ @round(at) + 3, ground - 6 };
    const feet: usize = @intFromFloat(ground - 3);
    for (feet..s.c.h) |y| for (0..s.c.w) |x| {
        const index = s.layer.px[y * s.c.w + x];
        if (index != 0) s.c.px[y * s.c.w + x] = index;
    };
    for (0..s.c.h) |y| for (0..s.c.w) |x| {
        const to = [2]f64{ float(x) - hip[0], float(y) - low - hip[1] };
        const from = [2]f64{
            hip[0] + to[0] * @cos(over) - to[1] * @sin(over),
            hip[1] + to[1] * @cos(over) + to[0] * @sin(over),
        };
        if (from[1] > ground - 3 or float(y) > ground + 2) continue;
        const index = s.layer.index_at(from[0], from[1]) orelse continue;
        if (index != 0) s.c.px[y * s.c.w + x] = index;
    };
    @memset(s.layer.px, 0);
}
