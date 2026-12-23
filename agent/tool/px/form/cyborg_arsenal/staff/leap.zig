//! the staff's light: thrusts, blows, the wheel, what each level sheds, the opened ground

const std = @import("std");
const shaft_fit = @import("shaft_fit.zig");
const ease = @import("engine:ease.zig");
const kit = @import("../kit.zig");
const pole = @import("pole.zig");
const Canvas = @import("../../Canvas.zig");
const Color = shaft_fit.Color;
const float = shaft_fit.float;
const since = shaft_fit.since;
const ground = shaft_fit.ground;

pub fn face(pose: shaft_fit.Pose, deg: f64) f64 {
    return if (pose.flip) 180 - deg else deg;
}

/// in his hand at the pose's angle
pub fn held(c: Canvas, cast: shaft_fit.Cast, pose: shaft_fit.Pose, look: pole.Look) !void {
    _ = try gripped(c, cast, pose, look);
}

/// the same; the roots of its two leaves, the leading one last
pub fn gripped(
    c: Canvas,
    cast: shaft_fit.Cast,
    pose: shaft_fit.Pose,
    look: pole.Look,
) ![2][2]f64 {
    const hand = shaft_fit.hand(cast, pose, "fist");
    const roots = try pole.locked(c, cast, hand, face(pose, pose.deg), pose.slide, look);
    pole.close(c, cast, pose, "fist");
    return roots;
}

/// the staff's leaf of light on its own: it flies flat, turns over once and breaks into its kind
pub fn flung_leaf(c: Canvas, from: [2]f64, to: f64, age: usize, level: usize) void {
    const flies = 6;
    const accent = pole.accents[level];
    if (since(age, flies)) |gone| return shed(c, .{ to, from[1] - 2 }, gone, .{
        .n = 6,
        .seed = 31,
        .dir = -70,
        .spread = 90,
        .far = 18,
        .level = level,
    });
    const u = ease.out(.cubic, float(age + 1) / flies);
    const x = from[0] + (to - from[0]) * u;
    lance(c, from[0], x - 6, from[1], @min(4, age), 2, level);
    const thin = ([flies]f64{ 1, 1.1, 0.7, 0.4, 0.8, 1 })[age];
    for ([_]f64{ 1, 0 }) |rim| shaft_fit.blade(c, .{ x - 14 - rim, from[1] }, 0, .{
        .len = 19 + 2 * rim,
        .half = &.{ 1.5 + rim, 3.6 * thin + rim, 4.6 * thin + rim, 3 * thin + rim, 0.6 + rim },
        .ramp = if (rim > 0) &.{.ink} else &.{ accent.rim, accent.lit[1], .snow },
    });
}

/// a thrust's torn air: a clean point in front, a comb behind
pub fn lance(
    c: Canvas,
    from: f64,
    to: f64,
    y: f64,
    age: usize,
    thick: f64,
    level: usize,
) void {
    if (age > 5) return;
    const bands = pole.accents[level].bands;
    const way: f64 = if (to > from) 1 else -1;
    const long = @abs(to - from);
    const eaten = ([_]f64{ 0, 0, 0.3, 0.52, 0.72, 0.86 })[age];
    var row: f64 = -thick;
    while (row <= thick) : (row += 1) {
        const lane = @abs(row) / (thick + 0.5);
        const seed: usize = @intFromFloat(row + thick);
        const frayed = 0.22 * shaft_fit.noise(seed, age / 2 + 3);
        const tail = long * @min(0.97, eaten + 0.3 * lane + frayed);
        var d = tail;
        while (d <= long - lane * lane * thick * 2.4) : (d += 1) {
            const cool = lane * 3 + float(age) * 0.7 + (1 - d / long) * 1.6;
            const tone = bands[@min(bands.len - 1, @as(usize, @intFromFloat(cool)))];
            c.put(from + way * d, y + row, tone);
        }
    }
}

pub const Blow = struct { seed: usize, big: f64 = 1, dir: f64 = -90, level: usize };

/// its light comes a frame after the foe's flash, two white shapes never at once
pub fn blow(c: Canvas, at: [2]f64, since_hit: usize, how: Blow) void {
    if (since_hit == 0) return;
    const age = since_hit - 1;
    // a dark rim, so that the blow stays a shape of its own before a white foe
    for ([_]f64{ 1, 0 }) |rim| if (rim == 0 or age < 3) shaft_fit.rays(c, at, age, .{
        .n = 7,
        .r = 5 * how.big + rim,
        .ramp = if (rim > 0) &.{pole.accents[how.level].halo} else pole.accents[how.level].rays,
        .fat = rim,
    });
    shed(c, at, age, .{
        .n = @intFromFloat(@round(if (how.level == 2) 1 + 2 * how.big else 4 * how.big)),
        .seed = how.seed,
        .dir = how.dir,
        .far = 17 * how.big,
        .level = how.level,
    });
}

pub const Shed = struct {
    n: usize,
    seed: usize,
    dir: f64 = -90,
    spread: f64 = 50,
    far: f64 = 18,
    level: usize,
};

/// the light that breaks off, a kind a level: needles, falling leaves, bolts
pub fn shed(c: Canvas, at: [2]f64, age: usize, how: Shed) void {
    // a leaf is a shape of its own, half as many are enough
    const n = if (how.level == 1) (how.n + 1) / 2 else how.n;
    for (0..n) |k| switch (how.level) {
        0 => needle(c, at, age, k, how),
        1 => falling(c, at, age, k, how),
        else => bolt(c, at, age, k, how),
    };
}

// straight and fast, longest at the start, it drops with its point down
fn needle(c: Canvas, at: [2]f64, age: usize, k: usize, how: Shed) void {
    const life = 9 + 7 * shaft_fit.noise(k + 3, how.seed);
    const part = float(age) / life;
    if (part >= 1) return;
    const ramp = pole.accents[how.level].shed;
    const deg = how.dir + (shaft_fit.noise(k, how.seed + 1) - 0.5) * 2 * how.spread;
    const far = how.far * (0.6 + 0.9 * shaft_fit.noise(how.seed + 2, k));
    const long = 7 * (1 - part) + 1;
    var last: [2]f64 = undefined;
    for (0..2) |end| {
        const now = @max(0, float(age) + float(end) * 0.8);
        const u = @min(1, now / life);
        const p = shaft_fit.tip(at, deg, far * (1 - (1 - u) * (1 - u) * (1 - u)));
        const y = @min(ground, p[1] + 0.09 * now * now);
        if (end == 1) {
            const lean = pole.angle(last, .{ p[0], y });
            const tail = shaft_fit.tip(.{ p[0], y }, lean + 180, long);
            const tone = ramp[@intFromFloat(part * float(ramp.len))];
            c.line(tail[0], tail[1], p[0], y, &.{tone});
            if (part < 0.6) c.put(p[0], y, .snow);
        }
        last = .{ p[0], y };
    }
}

// a point, a rib and a stem: tilted up, broad, on its edge, tilted down
const turning_leaf = [4][]const []const u8{
    &.{ "....kkk", "..kkSsk", ".kSSsok", ".kssok.", "kkkkk..", "k......" },
    &.{ "...kkk..", ".kkSSskk", "kkssook.", "..kkkk.." },
    &.{ "kk......", ".kkSskk.", "..ksookk", "...kkk.." },
    &.{ "kkk....", "kSskk..", "ksSSok.", ".kssok.", "..kkkkk", "......k" },
};

// flung up, then it turns over and rocks down from side to side and lies in the grass
fn falling(c: Canvas, at: [2]f64, age: usize, k: usize, how: Shed) void {
    const life = 26 + 12 * shaft_fit.noise(k + 3, how.seed);
    const part = float(age) / life;
    if (part >= 1) return;
    const deg = how.dir + (shaft_fit.noise(k, how.seed + 1) - 0.5) * 2 * how.spread;
    const far = how.far * (0.6 + 0.8 * shaft_fit.noise(how.seed + 2, k));
    const u = @min(1, float(age + 1) / 9);
    const p = shaft_fit.tip(at, deg, far * (1 - (1 - u) * (1 - u)));
    const sink = @max(0, float(age) - 5);
    const y = @min(ground + 1, p[1] + sink * 0.9);
    const lies = y > ground;
    const rock = @sin(sink * 0.34 + float(k) * 2) * @min(5, sink * 0.6);
    // it is dark by its last frames and sinks into the grass
    const cold = part > 0.8;
    const view = turning_leaf[if (lies) 2 else (age / 4 + k) % 4];
    for (view, 0..) |row, j| for (row, 0..) |cell, i| {
        const tone: Color = switch (cell) {
            'S' => if (cold) .orange else .snow,
            's' => if (cold) .rust else .sand,
            'o' => if (cold) .rust else .orange,
            'k' => if (part > 0.9) continue else .wine,
            else => continue,
        };
        c.put(p[0] + rock + float(i) - 3, y + float(j) - 3, tone);
    };
}

// it jumps from corner to corner, another way every second frame, and is gone
fn bolt(c: Canvas, at: [2]f64, age: usize, k: usize, how: Shed) void {
    const life: usize = 4 + @as(usize, @intFromFloat(4 * shaft_fit.noise(k + 3, how.seed)));
    if (age >= life) return;
    const deg = how.dir + (shaft_fit.noise(k, how.seed + 1) - 0.5) * 2 * how.spread;
    const far = how.far * (0.7 + 0.8 * shaft_fit.noise(how.seed + 2, k));
    const out = @min(1, float(age + 2) / 4);
    const gone = @max(0, float(age) - float(life) * 0.5) / float(life) * 1.8;
    const a = shaft_fit.tip(at, deg, 3 + far * gone);
    const b = shaft_fit.tip(at, deg, 3 + far * out);
    arc(c, a, b, how.seed + k * 7 + age / 2, age * 2 >= life);
}

/// a jagged arc between two points: white at its core, a red shade under it
pub fn arc(c: Canvas, a: [2]f64, b: [2]f64, seed: usize, dying: bool) void {
    const long = std.math.hypot(b[0] - a[0], b[1] - a[1]);
    if (long < 2) return;
    const count: usize = @max(2, @as(usize, @intFromFloat(long / 5)));
    const across: [2]f64 = .{ -(b[1] - a[1]) / long, (b[0] - a[0]) / long };
    for ([_]bool{ true, false }) |under| {
        var last = a;
        for (1..count + 1) |i| {
            const side: f64 = if ((i + seed) % 2 == 0) 1 else -1;
            const jag = if (i == count) 0 else side * (1.5 + 2.4 * shaft_fit.noise(i, seed));
            const on = kit.mix(a, b, float(i) / float(count));
            const p: [2]f64 = .{ on[0] + across[0] * jag, on[1] + across[1] * jag };
            const low: f64 = if (under) 1 else 0;
            const near = i * 2 <= count + 1;
            const alive: Color = if (near) .snow else .pink;
            const shade: Color = if (dying) .purple else .red;
            const core: Color = if (dying) .red else alive;
            const tone = if (under) shade else core;
            c.line(last[0], last[1] + low, p[0], p[1] + low, &.{tone});
            last = p;
        }
    }
}

pub const Wheel = struct { at: [2]f64, deg: f64, span: f64 = 130, fat: f64 = 5 };

/// the staff turned round its middle, two commas of light behind its leaves
pub fn wheel(c: Canvas, cast: shaft_fit.Cast, w: Wheel, look: pole.Look) !void {
    for ([_]f64{ 0, 180 }) |add| shaft_fit.sweep(c, .{
        .at = w.at,
        .rx = pole.reach + 1,
        .ry = pole.reach + 1,
        .a0 = w.deg + add - w.span,
        .a1 = w.deg + add,
        .thick = w.fat,
        .bands = pole.accents[look.level].bands,
        .strands = true,
        .floor = 63,
    });
    _ = try pole.locked(c, cast, w.at, w.deg, 0, look);
}

/// what is left of the wheel's light once the staff lies level in his hand
pub fn fading(c: Canvas, at: [2]f64, age: usize, level: usize) void {
    const dying = pole.accents[level].dying;
    for ([_]f64{ 0, 180 }) |add| shaft_fit.sweep(c, .{
        .at = at,
        .rx = pole.reach + 1,
        .ry = pole.reach + 1,
        .a0 = add - 100,
        .a1 = add,
        .thick = 6 - float(age),
        .eat = 0.15 + 0.22 * float(age),
        .bands = if (age < 2) dying else dying[1..],
        .strands = true,
        .floor = 63,
    });
}

/// even steps of 30 degrees a frame that the shaft's 24 angles hold, from level to level
pub fn stepped(age: usize) f64 {
    return ([_]f64{ 0, 26.565, 63.435 })[(age + 1) % 3] + 90 * float((age + 1) / 3);
}

/// the way the leaves went since the last frame, when the staff turned fast in his hand
pub fn wake(
    c: Canvas,
    cast: shaft_fit.Cast,
    poses: []const shaft_fit.Pose,
    t: usize,
    level: usize,
) void {
    if (t == 0) return;
    const pose = poses[t];
    const deg = pole.snap(face(pose, pose.deg));
    const old = pole.snap(face(poses[t - 1], poses[t - 1].deg));
    // half a turn more is the same staff
    const went = @mod(deg - old + 90, 180) - 90;
    if (@abs(went) < 20) return;
    const middle = shaft_fit.tip(shaft_fit.hand(cast, pose, "fist"), deg, -pose.slide);
    for ([_]f64{ 0, 180 }) |add| shaft_fit.sweep(c, .{
        .at = middle,
        .rx = pole.reach,
        .ry = pole.reach,
        .a0 = deg + add - went * 1.5,
        .a1 = deg + add,
        .thick = 5,
        .bands = pole.accents[level].dying,
        .strands = true,
        .floor = 63,
    });
}

/// the machine arm stretched out to where he holds it, the fist closed over the steel
pub fn stretched(c: Canvas, cast: shaft_fit.Cast, from: [2]f64, to: [2]f64) !void {
    const layer = try kit.fresh(cast);
    kit.bar(layer, from, to, 3, 2, &.{ .purple, .navy });
    for (0..3) |row| for (0..3) |column| {
        const tone: Color = if (row == 0 and column < 2) .snow else .purple;
        layer.put(to[0] - 1 + float(column), to[1] - 1 + float(row), tone);
    };
    kit.lay(c, layer, .ink, 63);
}

/// light driven into the earth: splits run from `x`, cool, and close
pub fn split(c: Canvas, x: f64, age: usize, ways: []const [2]f64, level: usize) void {
    if (age > 34) return;
    const shed_ramp = pole.accents[level].shed;
    const color = shed_ramp[@min(shed_ramp.len - 1, age / 7)];
    var far: f64 = 0;
    for (ways) |way| far = @max(far, @abs(way[0]));
    shaft_fit.glow(c, x, ground, (far + 8) * (1 - float(age) / 35));
    for (ways, 0..) |way, n| {
        const u = @min(1, float(age + 1) / 5);
        const steps: usize = @intFromFloat(@abs(way[0]) / 6 + 1);
        const shut = @max(0, float(age) - 18) / 17;
        var last: [2]f64 = .{ x, ground };
        for (1..steps + 1) |k| {
            const part = float(k) / float(steps);
            if (part > u + 0.1) break;
            const jag = (shaft_fit.noise(k, n + 3) - 0.5) * 4;
            const p: [2]f64 = .{ x + way[0] * part, ground + way[1] * part + jag };
            if (1 - part > shut) {
                c.line(last[0], last[1] + 1, p[0], p[1] + 1, &.{.navy});
                c.line(last[0], last[1], p[0], p[1], &.{color});
            }
            last = p;
        }
    }
}

const Standing = struct { half: []const f64, lean: f64, long: f64 = 1 };
// a lancet; one leaf with a young one at its foot; a blade with hooks
const standing = [3][]const Standing{
    &.{.{ .half = &.{ 1.8, 2.8, 3.2, 2.6, 1.6, 0.5 }, .lean = 10 }},
    &.{
        .{ .half = &.{ 1.2, 1.2, 1.8, 1.6, 1, 0.5 }, .lean = -34, .long = 0.45 },
        .{ .half = &.{ 1.8, 1.8, 3.2, 3, 1.8, 0.5 }, .lean = 12 },
    },
    &.{.{
        .half = &.{ 2.2, 1.8, 1.5, 1.4, 1.4, 4.6, 3.6, 2.8, 2.2, 1.8, 1.4, 1, 0.5 },
        .lean = 12,
    }},
};

pub const Leaf = struct { long: f64, falls: usize, level: usize };

/// a leaf of light out of the ground, of the level's own shape: up in two frames, it stands until
/// `falls`, then it breaks into what the level sheds
pub fn stands_up(c: Canvas, cast: shaft_fit.Cast, at: [2]f64, age: usize, leaf: Leaf) !void {
    const level = leaf.level;
    const long = leaf.long;
    const breaks = 4;
    if (age < leaf.falls + breaks) {
        const grown = ([_]f64{ 0.55, 1.12, 1.04, 1 })[@min(3, age)];
        const accent = pole.accents[level];
        const layer = try kit.fresh(cast);
        const torn = shaft_fit.since(age, leaf.falls);
        const alive: []const Color = &.{ accent.rim, accent.lit[1], .snow };
        const born: []const Color = &.{ accent.rim, .snow };
        const whole = if (age < 2) born else alive;
        const ramp = if (torn != null) accent.dying[0..2] else whole;
        for (standing[level]) |shape| {
            var half: [13]f64 = undefined;
            for (shape.half, half[0..shape.half.len]) |w, *out| out.* = w * (0.8 + long / 60);
            shaft_fit.blade(layer, .{ at[0], at[1] + 2 }, shape.lean - 90, .{
                .len = long * grown * shape.long,
                .half = half[0..shape.half.len],
                .ramp = ramp,
            });
        }
        if (torn) |gone| kit.tear(layer, 0.25 + 0.2 * float(gone), age);
        kit.lay(c, layer, if (torn == null) .ink else accent.halo, at[1] + 1);
    }
    kit.clods(c, at, age, @intFromFloat(at[0]), .{ .n = 3, .up = 2.6, .out = 1.2, .grass = true });
    const gone = shaft_fit.since(age, leaf.falls) orelse return;
    shed(c, .{ at[0] + long * 0.14, at[1] - long * 0.6 }, gone, .{
        .n = 2,
        .seed = @intFromFloat(at[0]),
        .far = 12,
        .dir = -70,
        .level = level,
    });
}

pub const Fire = struct { part: f64 = 1, level: usize };

/// the light that burns on both leaves after a slam, of the level's kind: straight tongues, leaning
/// ones that curl, jagged ones; the leaves keep their length
pub fn burning(c: Canvas, roots: [2][2]f64, t: usize, fire: Fire) void {
    const accent = pole.accents[fire.level];
    const deg = pole.angle(roots[0], roots[1]);
    for (roots, [_]f64{ deg + 180, deg }, 0..) |root, way, end| for (0..3) |k| {
        // at his own end only the point burns, he stays clear
        if (end == 0 and k < 2) continue;
        const beat = t / 2 + end;
        const high = @round((4 + 5 * shaft_fit.noise(k + 3 + end * 5, beat)) * fire.part);
        if (high < 1) continue;
        const at = shaft_fit.tip(root, way, 1 + float(k) * 4);
        const side: f64 = if ((beat + k) % 2 == 0) -1 else 1;
        if (fire.level == 2) {
            const top: [2]f64 = .{ at[0] + side * 3, at[1] - 4 - high };
            arc(c, .{ at[0], at[1] - 1 }, top, beat + k, high < 4);
            continue;
        }
        var up: f64 = 0;
        while (up <= high) : (up += 1) {
            const u = up / high;
            const bent = if (fire.level == 0) 0 else side * 3 * u * u;
            const x = @round(at[0] + bent);
            const y = @round(at[1]) - 2 - up;
            const wide: f64 = if (u < 0.5) 1 else 0;
            var dx = -wide;
            while (dx <= wide) : (dx += 1) {
                const tone = if (dx == 0 and u < 0.6) .snow else accent.rays[1];
                c.put(x + dx, y, tone);
            }
        }
        c.put(@round(at[0]) + side * 2, @round(at[1]) - 4 - high, accent.rays[3]);
    };
}

pub fn earth(c: Canvas, x: f64, age: usize, seed: usize, big: f64) void {
    kit.clods(c, .{ x, ground - 2 }, age, seed, .{
        .n = @intFromFloat(5 * big),
        .up = 2.4 + big * 0.5,
        .out = 1.3 + big * 0.3,
        .grass = true,
    });
    // all of it goes on ahead, he stays clear
    shaft_fit.dust(c, x + 2, ground, age, 2 + big * 0.5, 9 * big, seed);
    shaft_fit.dust(c, x + 8, ground, age, 2.4 + big * 0.7, 15 * big, seed + 3);
}

/// what a crab spits at him: a drop with a tail
pub fn spit(c: Canvas, at: [2]f64, way: f64, t: usize, ours: bool) void {
    const rim: Color = if (ours) .sky else .orange;
    const tail: Color = if (ours) .purple else .rust;
    c.disc(at[0], at[1], 2.5, .ink, 1);
    c.disc(at[0], at[1], 1.6, rim, 1);
    c.put(at[0] + way, at[1], .snow);
    c.put(at[0], at[1] - 1, .snow);
    for (0..3) |k| {
        const back = 4 + float(k) * 2;
        const wave: f64 = if ((t / 2 + k) % 2 == 0) 0 else 1;
        c.put(at[0] - way * back, at[1] + wave - 0.5, tail);
        c.put(at[0] - way * (back - 1), at[1] + wave - 0.5, if (k == 0) rim else tail);
    }
}

/// flat copies of him where he just was
pub fn ghosts(
    c: Canvas,
    cast: shaft_fit.Cast,
    poses: []const shaft_fit.Pose,
    t: usize,
    level: usize,
) void {
    for (pole.accents[level].ghosts, 1..) |tone, k| {
        const old = poses[t -| k * 2];
        if (@abs(old.x - poses[t].x) + @abs(old.lift - poses[t].lift) < 3) continue;
        shaft_fit.ghost(c, cast, old, tone, 0.62 - 0.16 * float(k));
    }
}
