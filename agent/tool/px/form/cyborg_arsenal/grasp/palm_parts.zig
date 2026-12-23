//! the jointed machine arm, a foe by its facings, earth, dust, light on the grass

const std = @import("std");
const palette = @import("palette");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const art = @import("art");
const Rig = @import("../../Rig.zig");
const foe_views = @import("../auger/foe_views.zig");
const ease = @import("engine:ease.zig");

pub const float = form_fx.float;
pub const noise = form_fx.noise;
pub const ground = form_fx.ground;
pub const Color = palette.Color;
pub const Cast = cyborg_ideas.Cast;
pub const Pose = cyborg_ideas.Pose;
pub const since = cyborg_ideas.since;

pub const right: f64 = 0;
pub const left: f64 = std.math.pi;
pub const up: f64 = -std.math.pi / 2.0;

pub fn mix(a: f64, b: f64, u: f64) f64 {
    return a + (b - a) * std.math.clamp(u, 0, 1);
}

pub fn part(t: usize, from: usize, long: usize) f64 {
    if (t < from) return 0;
    return @min(1, float(t - from + 1) / float(long));
}

pub fn eased(curve: ease.Curve, t: usize, from: usize, long: usize) f64 {
    return ease.out(curve, part(t, from, long));
}

pub fn color_at(ramp: []const Color, u: f64) Color {
    const step: usize = @intFromFloat(std.math.clamp(u, 0, 1) * float(ramp.len));
    return ramp[@min(ramp.len - 1, step)];
}

// chunks of 2 px fall out of a shape as `keep` goes down, a tear and no dither
fn torn(x: f64, y: f64, seed: usize, keep: f64) bool {
    if (keep >= 1) return true;
    const column: i64 = @intFromFloat(@floor(x / 2));
    const row: i64 = @intFromFloat(@floor(y / 2));
    return noise(@intCast(@mod(column, 64) + 3), @as(usize, @intCast(@mod(row, 64))) * 7 + seed) <
        keep;
}

pub const Turn = struct {
    angle: f64 = 0,
    scale: f64 = 1,
    /// pressed together from the sides
    thin: f64 = 1,
    flip: bool = false,
    solid: ?Color = null,
    ramp: ?[]const Color = null,
    /// single colours changed, from and to
    swap: []const [2]Color = &.{},
};

/// rows turned about their middle
pub fn turned(c: Canvas, rows: []const []const u8, at: [2]f64, how: Turn) void {
    const w = float(rows[0].len);
    const h = float(rows.len);
    turned_about(c, rows, at, .{ w / 2 - 0.5, h / 2 - 0.5 }, how);
}

pub fn turned_about(
    c: Canvas,
    rows: []const []const u8,
    at: [2]f64,
    pivot: [2]f64,
    how: Turn,
) void {
    const w = float(rows[0].len);
    const h = float(rows.len);
    const reach = @ceil(std.math.hypot(w, h) * how.scale);
    const cos = @cos(how.angle) / how.scale;
    const sin = @sin(how.angle) / how.scale;
    const cx = @round(at[0]);
    const cy = @round(at[1]);
    var dy = -reach;
    while (dy <= reach) : (dy += 1) {
        var dx = -reach;
        while (dx <= reach) : (dx += 1) {
            const wide = dx / how.thin;
            const across = wide * cos + dy * sin;
            const u = @round((if (how.flip) -across else across) + pivot[0]);
            const v = @round(-wide * sin + dy * cos + pivot[1]);
            if (u < 0 or v < 0 or u >= w or v >= h) continue;
            const index = rows[@intFromFloat(v)][@intFromFloat(u)];
            if (index == 0 or index == art.Grid.hole) continue;
            const own: Color = @fromBackingInt(@as(u4, @intCast(index)));
            const shown = pick: {
                if (own == .ink) break :pick own;
                if (how.solid) |solid| break :pick solid;
                if (how.ramp) |ramp| break :pick ramp[@min(ramp.len - 1, form_fx.rank(own))];
                for (how.swap) |pair| if (pair[0] == own) break :pick pair[1];
                break :pick own;
            };
            c.put(cx + dx, cy + dy, shown);
        }
    }
}

const cuff = Canvas.rows(&.{
    ".kkkk.",
    "kiiipk",
    "ksiwpk",
    "ksiwpk",
    "kiiwpk",
    "kpppwk",
    ".kkkk.",
});

pub const fist = Canvas.rows(&.{
    "..kkkkk..",
    ".kpppppk.",
    "kkssssipk",
    "kssssiipk",
    "ksWskkkkk",
    "kisiikipk",
    "kkiiikipk",
    ".kkkkkkk.",
});

pub const palm = Canvas.rows(&.{
    "....kkkk.",
    "..kkksWsk",
    ".kpikkssk",
    "kippskkkk",
    "ksiipssWk",
    "ksiipkkkk",
    "kiippssik",
    ".kpikkkkk",
    "..kkpiik.",
    "....kkk..",
});

pub const Hand = struct {
    rows: []const []const u8 = fist,
    scale: f64 = 1,
    solid: ?Color = null,
    swap: []const [2]Color = &.{},
};

/// the arm from shoulder to hand; past its own length the piston shows
pub fn machine(c: Canvas, shoulder: [2]f64, hand: [2]f64, how: Hand) void {
    const angle = std.math.atan2(hand[1] - shoulder[1], hand[0] - shoulder[0]);
    const step = std.math.pi / 12.0;
    const snapped = @round(angle / step) * step;
    const long = std.math.hypot(hand[0] - shoulder[0], hand[1] - shoulder[1]);
    if (long > 5) {
        const from = polar(shoulder, angle, 2);
        c.line(from[0], from[1], hand[0], hand[1], &.{ .ink, .blue, .snow, .navy, .ink });
        var d: f64 = 7;
        while (d < long - 5) : (d += 4) {
            const at = polar(shoulder, angle, d);
            const nx = -@sin(angle);
            const ny = @cos(angle);
            c.line(at[0] - nx, at[1] - ny, at[0] + nx, at[1] + ny, &.{.navy});
        }
    }
    const flip = @cos(snapped) < -0.1;
    const turn = if (flip) snapped - std.math.pi else snapped;
    turned(c, cuff, shoulder, .{ .angle = turn, .flip = flip, .solid = how.solid });
    turned(c, how.rows, hand, .{
        .angle = turn,
        .flip = flip,
        .scale = how.scale,
        .solid = how.solid,
        .swap = how.swap,
    });
}

pub fn polar(from: [2]f64, angle: f64, far: f64) [2]f64 {
    return .{ from[0] + @cos(angle) * far, from[1] + @sin(angle) * far };
}

pub const Stand = struct { lift: f64 = 0, flip: bool = false, tint: ?form_fx.Tint = null };

/// him without his machine arm, whose shoulder is given back
pub fn man(c: Canvas, cast: Cast, pose: Pose, how: Stand) [2]f64 {
    const rig = cast.rig(pose.move);
    form_fx.shade(c, pose.x, ground + 1, 7);
    if (how.flip) {
        rig.put(cast.env.arena, c, pose.frame, pose.x, ground - how.lift, .{ .flip = true }) catch
            @panic("oom");
    } else form_fx.body(c, rig, pose.frame, pose.x, ground - how.lift, how.tint);
    const mark = rig.mark("paul", pose.frame, 0, ground - how.lift);
    return .{ @round(pose.x + if (how.flip) -mark.x else mark.x), @round(mark.y) };
}

pub const Mob = struct {
    x: f64,
    lift: f64 = 0,
    // 0 looks at him, a quarter turn is the next facing: from the front, away, from behind
    angle: f64 = 0,
    solid: ?Color = null,
    // the light round it that says: now
    rim: ?Color = null,
    hurt: ?usize = null,
    jab: ?usize = null,
    walk: ?usize = null,
    shadow: bool = true,
};

pub const mob_middle = 8;

/// a foe is only ever one of its own pictures, turned by its facings, never by its pixels
pub fn mob(c: Canvas, cast: Cast, t: usize, how: Mob) void {
    if (how.shadow) form_fx.shade(c, how.x, ground + 1, @max(3, 7 - how.lift * 0.12));
    const quarter: u2 = @intFromFloat(@mod(@round(how.angle / (std.math.pi / 2.0)), 4));
    const y = ground - how.lift;
    if (quarter % 2 == 1) {
        const rows = foe_views.crab[quarter / 2];
        const foot = float(rows.len - 1);
        return glyphs(c, rows, how.x, y, .{ .middle = 16, .foot = foot, .how = how });
    }
    const jab = if (how.jab != null) cast.env.rig("crab_jab", cast.crab_idle.spec) catch
        @panic("no crab_jab") else cast.crab_idle;
    const rig, const frame = pick: {
        if (how.jab) |step| break :pick .{ jab, step };
        if (how.hurt) |step| break :pick .{ cast.crab_hurt, step };
        if (how.walk) |step| break :pick .{ cast.crab_walk, step % cast.crab_walk.frames.len };
        break :pick .{ cast.crab_idle, (t / 6) % 2 };
    };
    const put: Rig.Put = .{ .flip = quarter == 0, .recolor = how.solid };
    const rows = @min(frame, rig.frames.len - 1);
    if (how.rim) |rim| for (rig.frames[rows], 0..) |row, j| for (row, 0..) |index, i| {
        if (index == 0 or index == art.Grid.hole) continue;
        const from = float(i) - rig.spec.center;
        const at = [2]f64{ how.x + if (put.flip) -from else from, y + float(j) - rig.spec.ground };
        for (sides) |side| c.put(at[0] + side[0], at[1] + side[1], rim);
    };
    rig.put(cast.env.arena, c, rows, how.x, y, put) catch @panic("oom");
}

const sides = [_][2]f64{ .{ -1, 0 }, .{ 1, 0 }, .{ 0, -1 }, .{ 0, 1 } };
const Seen = struct { middle: f64, foot: f64, how: Mob, flip: bool = false };

/// a picture written in letters, `foot` its row on the ground
pub fn glyphs(c: Canvas, rows: foe_views.View, x: f64, y: f64, seen: Seen) void {
    for (0..2) |over| for (rows, 0..) |row, j| for (row, 0..) |glyph, i| {
        const index = art.Grid.glyph_index(glyph) orelse 0;
        if (index == 0 or index == art.Grid.hole) continue;
        const across = float(i) - seen.middle;
        const at = [2]f64{ x + if (seen.flip) -across else across, y + float(j) - seen.foot };
        if (over == 0) {
            const rim = seen.how.rim orelse continue;
            for (sides) |side| c.put(at[0] + side[0], at[1] + side[1], rim);
        } else if (seen.how.solid != null and index != @backingInt(Color.ink)) {
            c.put(at[0], at[1], seen.how.solid.?);
        } else c.put_raw(at[0], at[1], index);
    };
}

/// a lozenge from its root along `angle`, thickest a third of the way
pub fn blade(c: Canvas, root: [2]f64, angle: f64, long: f64, wide: f64, color: Color) void {
    if (long < 0.5) return;
    var d: f64 = 0;
    while (d <= long) : (d += 0.5) {
        const u = d / long;
        const half = wide / 2 * (if (u < 0.33) 0.35 + u * 1.97 else (1 - u) / 0.67);
        const at = polar(root, angle, d);
        const nx = -@sin(angle);
        const ny = @cos(angle);
        var s = -half;
        while (s <= half) : (s += 0.5) c.put(at[0] + nx * s, at[1] + ny * s, color);
    }
}

const chips = [_][]const []const u8{
    Canvas.rows(&.{ ".kkk.", "ksook", "kouwk", ".kkk." }),
    Canvas.rows(&.{ ".kk.", "ksok", "kowk", ".kk." }),
    Canvas.rows(&.{ "kkkk..", "kssok.", ".kouwk", "..kkk." }),
    Canvas.rows(&.{ ".kkkk.", "ksoouk", "kouuwk", "kuuwwk", ".kkkk." }),
};

pub const earth = [_]Color{ .ink, .wine, .rust, .rust, .sand };
pub const iron = [_]Color{ .ink, .navy, .blue, .sky, .snow };

pub const Throw = struct {
    count: usize,
    angle: f64 = up,
    spread: f64 = 1.6,
    speed: f64 = 2.6,
    life: usize = 24,
    ramp: []const Color = &earth,
    big: bool = false,
    pull: f64 = 0.22,
};

/// lumps thrown on arcs that turn, land, lie and are gone
pub fn scatter(c: Canvas, age: usize, from: [2]f64, seed: usize, how: Throw) void {
    for (0..how.count) |k| {
        const early = noise(k + 5, seed) * float(how.life) * 0.4;
        const own = how.life - @as(usize, @intFromFloat(early));
        if (age >= own) continue;
        const a = how.angle + (noise(k + 1, seed) - 0.5) * how.spread;
        const speed = how.speed * (0.5 + noise(k + 9, seed) * 0.7);
        const at = fall(from, a, speed, how.pull, float(age));
        const lying = at[1] >= ground - 1;
        const shape = pick: {
            if (float(age) > float(own) * 0.75) break :pick 1;
            if (how.big) break :pick 3;
            break :pick k % 3;
        };
        const turn: f64 = if (lying) 0 else @round(float(age) * (0.3 + noise(k, seed) * 0.4)) * 0.8;
        turned(c, chips[shape], at, .{ .angle = turn, .ramp = how.ramp });
    }
}

/// a throw's place after `age`, sliding to rest where it meets the ground
pub fn fall(from: [2]f64, angle: f64, speed: f64, pull: f64, age: f64) [2]f64 {
    const vx = @cos(angle) * speed;
    const vy = @sin(angle) * speed;
    const floor = ground + 1 + @mod(@abs(angle * 7), 3);
    const lands = (-vy + @sqrt(vy * vy + 2 * pull * @max(0, floor - from[1]))) / pull;
    if (age <= lands) return .{ from[0] + vx * age, from[1] + vy * age + pull / 2 * age * age };
    const slide = 1 - @exp(-(age - lands) * 0.4);
    return .{ from[0] + vx * (lands + slide * 2), floor };
}

pub const Puff = struct {
    life: usize = 18,
    size: f64 = 4,
    // which way it leans, px a frame at its birth
    push: f64 = 1.4,
    rise: f64 = 0.35,
    count: usize = 6,
    ramp: []const Color = &.{ .wine, .rust, .sand },
};

/// a rolling cloud: spikes for two frames, then lumps lit from above, then torn from its foot
pub fn puff(c: Canvas, age: usize, at: [2]f64, seed: usize, how: Puff) void {
    if (age >= how.life) return;
    const a = float(age);
    const u = a / float(how.life);
    if (age < 2) {
        const lean: f64 = if (how.push < 0) left + 0.35 else -0.35;
        for (0..3) |k| blade(
            c,
            .{ at[0], at[1] - float(k) * 1.5 },
            lean + (float(k) - 1) * 0.3 * std.math.sign(how.push),
            how.size * (1.2 + a) * (1 - float(k) * 0.2),
            how.size * 0.6,
            how.ramp[@min(how.ramp.len - 1, 2 - k)],
        );
        return;
    }
    const far = how.push * 4 * (1 - @exp(-a / 5.0));
    const keep = if (u < 0.45) 1 else 1.2 - (u - 0.45) * 2.2;
    const swell = 0.65 + 0.35 * @sin(@min(1, u * 1.8) * 1.57);
    for (0..how.count) |k| {
        const own = noise(k, seed + 7);
        const behind = float(k) / float(how.count);
        const r = how.size * swell * (0.42 + 0.42 * own);
        const spread = how.size * (0.7 + u) * (behind * 2 - 0.7);
        const x = at[0] + far - spread * std.math.sign(how.push);
        const lump = how.size * noise(seed + 3, k) * (0.6 + u * 0.8);
        const y = at[1] - r * 0.7 - lump - a * how.rise * (0.6 + own);
        for (how.ramp, 0..) |color, tone| {
            const shift = float(tone);
            const inner = r - shift * (0.9 + shift * 0.35);
            if (inner < 0.6 and tone > 0) continue;
            var dy = -@ceil(inner);
            while (dy <= @ceil(inner)) : (dy += 1) {
                var dx = -@ceil(inner);
                while (dx <= @ceil(inner)) : (dx += 1) {
                    if (dx * dx + dy * dy > inner * inner + 0.4) continue;
                    const px = @round(x) + dx - shift * 0.4;
                    const py = @round(y) + dy - shift * 0.8;
                    if (py > ground + 5 or !torn(px, py, seed + k, keep)) continue;
                    c.put(px, py, color);
                }
            }
        }
    }
}

/// cracks running out over the ground, seen from above
pub fn cracks(c: Canvas, x: f64, grow: f64, arms: usize, seed: usize, keep: f64) void {
    for (0..arms) |k| {
        const a = std.math.tau * (float(k) + noise(k, seed) * 0.6) / float(arms);
        var at: [2]f64 = .{ x, ground };
        const long = grow * (0.6 + noise(seed, k) * 0.6);
        var d: f64 = 0;
        while (d < long) : (d += 1) {
            const bend = (noise(@intFromFloat(d / 3), k * 5 + seed) - 0.5) * 2.4;
            at[0] += @cos(a + bend);
            at[1] += @sin(a + bend) * 0.45;
            if (!torn(at[0], at[1], seed, keep)) continue;
            c.put(at[0], at[1], .ink);
            if (d < long * 0.5) c.put(at[0], at[1] + 1, .wine);
        }
    }
}

/// grass blades laid over by `lean` px from a middle outward, over `half` px either side
pub fn blown(c: Canvas, x: f64, half: f64, lean: f64, seed: usize) void {
    const count: usize = @intFromFloat(@max(2, half / 3));
    for (0..count * 2) |k| {
        const dx = (float(k) + noise(k, seed)) * 3 - half;
        const row = ground + @floor(noise(k + 4, seed) * 6) - 1;
        const away = lean * std.math.sign(dx) * (1 - @abs(dx) / (half + 4));
        c.put(x + dx, row, .navy);
        c.line(x + dx, row - 1, x + dx + away, row - 3 + @abs(away) * 0.3, &.{.lime});
    }
}

/// bright things light the grass under them
pub fn glow(c: Canvas, x: f64, half: f64, hot: Color, seed: usize) void {
    var dy: f64 = -4;
    while (dy <= 7) : (dy += 1) {
        var dx = -half;
        while (dx <= half) : (dx += 1) {
            const d = std.math.hypot(dx / half, dy / 6.0);
            if (d > 1 or !Canvas.keep_at(x + dx, ground + dy, 1.05 - d)) continue;
            const under = c.index_at(x + dx, ground + dy) orelse continue;
            if (under != @backingInt(Color.green) and under != @backingInt(Color.lime)) continue;
            c.put(x + dx, ground + dy, if (d < 0.35 and (seed / 2) % 2 == 0) hot else .lime);
        }
    }
}

/// strokes round an empty middle, two of them long
pub fn rays(c: Canvas, at: [2]f64, age: usize, size: f64, ramp: []const Color, seed: usize) void {
    if (age > 4) return;
    for (0..8) |k| {
        const a = (float(k) + noise(k, seed + age) * 0.7) * std.math.tau / 8;
        const long = size * (if (k % 4 == 1) @as(f64, 1.5) else 0.6 + noise(k, seed) * 0.4);
        const from = polar(at, a, size * (0.3 + float(age) * 0.28));
        blade(c, from, a, long * (1 - float(age) * 0.16), 2.4, ramp[@min(ramp.len - 1, age / 2)]);
    }
}

pub const Burst = struct {
    long: f64,
    high: f64,
    seed: usize = 1,
    angle: f64 = 0,
    // how far under its axis the ground is
    floor: f64 = 99,
    ramp: [4]Color = .{ .snow, .sand, .orange, .rust },
};

/// a blow's burst out of a point: a clean root, a front of teeth, white at its heart; from its
/// third frame on the root is empty and only the teeth fly on
pub fn burst(c: Canvas, from: [2]f64, age: usize, how: Burst) void {
    const a = float(age);
    const cos = @cos(how.angle);
    const sin = @sin(how.angle);
    const reach = how.long * (0.7 + 0.3 * @min(1, a / 2)) + a * 1.5;
    const eaten = if (age < 2) 0 else (a - 1) * 0.24;
    var s = -how.high * 1.2;
    while (s <= @min(how.high * 1.2, how.floor)) : (s += 0.5) {
        const lane: usize = @intFromFloat(@floor((s + 60) / 2));
        const tooth = 0.55 + 0.45 * noise(lane, how.seed);
        const side = @abs(s) / (how.high * 1.2);
        const front = reach * tooth * (1 - side * side * 0.75);
        var d = @min(front * 0.9, reach * eaten * (0.5 + noise(lane, how.seed + 9)));
        while (d < front) : (d += 0.5) {
            const u = d / reach;
            const open = how.high * 1.2 * @sqrt(@min(1, u * 1.7 + 0.04));
            if (@abs(s) > open) continue;
            const edge = @max(@abs(s) / open, d / front) + a * 0.12;
            const tone: usize = pick: {
                if (edge < 0.55) break :pick 0;
                if (edge < 0.75) break :pick 1;
                if (edge < 0.9) break :pick 2;
                break :pick 3;
            };
            c.put(from[0] + cos * d - sin * s, from[1] + sin * d + cos * s, how.ramp[tone]);
        }
    }
}
