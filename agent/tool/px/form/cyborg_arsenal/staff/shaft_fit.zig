//! the sets' shared tools: keys with a weapon angle, thrown crabs, blades, sweeps, debris

const std = @import("std");
const palette = @import("palette");
const art = @import("art");
const ease = @import("engine:ease.zig");
const Canvas = @import("../../Canvas.zig");
const Rig = @import("../../Rig.zig");
const form_fx = @import("../../fx.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");

pub const Cast = cyborg_ideas.Cast;
pub const is = cyborg_ideas.is;
pub const since = cyborg_ideas.since;
pub const float = form_fx.float;
pub const noise = form_fx.noise;
pub const ground = form_fx.ground;
pub const Color = palette.Color;
const frames = cyborg_ideas.frames;
pub const rad = std.math.pi / 180.0;

/// a pose held for `hold` frames; x, y, lift and deg are where it ends
pub const Key = struct {
    move: []const u8,
    frame: u8 = 0,
    hold: u8,
    x: ?f64 = null,
    // the line in the field he stands on
    y: ?f64 = null,
    lift: ?f64 = null,
    // a hop over the key on top of the lift
    hop: f64 = 0,
    // the weapon's angle as he faces: 0 ahead, -90 up
    deg: ?f64 = null,
    // where the hand holds it, px from its middle toward the leading leaf
    slide: ?f64 = null,
    flip: bool = false,
    quarter: u8 = 0,
    out: ?ease.Curve = null,
};

pub const Pose = struct {
    move: []const u8,
    frame: u8,
    x: f64,
    y: f64,
    lift: f64,
    deg: f64,
    slide: f64,
    flip: bool,
    quarter: u8,
    key: usize,
    age: usize,
};

pub fn plan(start: [2]f64, deg: f64, keys: []const Key) [frames]Pose {
    var out: [frames]Pose = undefined;
    var from = [5]f64{ start[0], start[1], 0, deg, -6 };
    var t: usize = 0;
    for (0..frames) |_| {
        if (t >= frames) break;
        for (keys, 0..) |key, index| {
            const to = [5]f64{
                key.x orelse from[0],
                key.y orelse from[1],
                key.lift orelse from[2],
                key.deg orelse from[3],
                key.slide orelse from[4],
            };
            // he breathes where he only stands
            const calm = std.mem.eql(u8, key.move, "sf_rest");
            for (0..key.hold) |age| {
                if (t >= frames) return out;
                const part = float(age + 1) / float(key.hold);
                const u = if (key.out) |curve| ease.out(curve, part) else part;
                var at: [5]f64 = undefined;
                for (&at, from, to) |*v, a, b| v.* = a + (b - a) * u;
                out[t] = .{
                    .move = key.move,
                    .frame = if (calm and age % 16 > 7) 1 else key.frame,
                    .x = @round(at[0]),
                    .y = @round(at[1]),
                    .lift = @round(at[2] + 4 * key.hop * part * (1 - part)),
                    .deg = at[3],
                    .slide = at[4],
                    .flip = key.flip,
                    .quarter = key.quarter,
                    .key = index,
                    .age = age,
                };
                t += 1;
            }
            from = to;
        }
    }
    return out;
}

pub fn start_of(keys: []const Key, index: usize) usize {
    var t: usize = 0;
    for (keys[0..index]) |key| t += key.hold;
    return t;
}

pub const Put = struct {
    flip: bool = false,
    quarter: u8 = 0,
    hub: f64 = 10,
    // pressed flat: the share of its height left
    tall: f64 = 1,
    solid: ?Color = null,
    keep: f64 = 1,
};

/// a rig frame turned by quarters round `hub` px over its feet
pub fn put(c: Canvas, rig: Rig, frame: usize, x: f64, gy: f64, how: Put) void {
    for (rig.frames[frame], 0..) |row, j| for (row, 0..) |index, i| {
        if (index == 0 or index == art.Grid.hole) continue;
        const over = (float(j) - rig.spec.ground) * how.tall;
        var at: [2]f64 = .{ float(i) - rig.spec.center, over + how.hub };
        if (how.flip) at[0] = -at[0];
        at = turned(at, how.quarter);
        const px = @round(x) + at[0];
        const py = @round(gy) + at[1] - how.hub;
        if (how.keep < 1 and !Canvas.keep_at(px, py, how.keep)) continue;
        const outline = index == @backingInt(Color.ink) and how.keep >= 1;
        if (how.solid) |color| {
            c.put(px, py, if (outline) .ink else color);
        } else c.put_raw(px, py, index);
    };
}

fn turned(at: [2]f64, quarter: u8) [2]f64 {
    return switch (quarter % 4) {
        0 => at,
        1 => .{ -at[1], at[0] },
        2 => .{ -at[0], -at[1] },
        else => .{ at[1], -at[0] },
    };
}

pub fn body(c: Canvas, cast: Cast, pose: Pose, solid: ?Color) void {
    form_fx.shade(c, pose.x, pose.y + 1, @max(4, 7 - pose.lift / 8));
    put(c, cast.rig(pose.move), pose.frame, pose.x, pose.y - pose.lift, .{
        .flip = pose.flip,
        .quarter = pose.quarter,
        .solid = solid,
    });
}

pub fn ghost(c: Canvas, cast: Cast, pose: Pose, color: Color, keep: f64) void {
    put(c, cast.rig(pose.move), pose.frame, pose.x, pose.y - pose.lift, .{
        .flip = pose.flip,
        .quarter = pose.quarter,
        .solid = color,
        .keep = keep,
    });
}

pub fn hand(cast: Cast, pose: Pose, name: []const u8) [2]f64 {
    const hub = 10;
    const m = cast.rig(pose.move).mark(name, pose.frame, 0, hub);
    const at = turned(.{ if (pose.flip) -m.x else m.x, m.y }, pose.quarter);
    return .{ @round(pose.x + at[0]), @round(pose.y - pose.lift - hub + at[1]) };
}

/// the frame of a blow that does not come
pub const never = frames;
pub const Blow = struct {
    at: usize,
    push: f64 = 4,
    hop: f64 = 0,
    quarters: f64 = 0,
    time: f64 = 7,
};
pub const Mob = struct {
    x: f64,
    y: f64 = ground,
    flip: bool = true,
    walk: bool = false,
    tall: f64 = 1,
};

/// a crab, white on a blow, thrown and tumbling; the middle of its shell
pub fn crab(c: Canvas, cast: Cast, t: usize, mob: Mob, blows: []const Blow) [2]f64 {
    var x = mob.x;
    var lift: f64 = 0;
    var quarter: u8 = 0;
    var flash = false;
    var hurt: ?usize = null;
    for (blows) |blow| if (since(t, blow.at)) |age| {
        const part = @min(1, float(age + 1) / blow.time);
        x += blow.push * ease.out(.cubic, part);
        lift += 4 * blow.hop * part * (1 - part);
        quarter = @intFromFloat(@mod(@trunc(blow.quarters * part), 4));
        flash = flash or age < 1;
        if (age < 9 or part < 1) hurt = @min(2, age / 3);
    };
    const calm = if (mob.walk) cast.crab_walk else cast.crab_idle;
    const rig = if (hurt != null) cast.crab_hurt else calm;
    const frame = hurt orelse if (mob.walk) (t / 3) % rig.frames.len else (t / 6) % 2;
    form_fx.shade(c, x, mob.y + 1, @max(3, 7 - lift / 6));
    put(c, rig, frame, x, mob.y - lift, .{
        .flip = mob.flip,
        .quarter = quarter,
        .hub = 7,
        .tall = mob.tall,
        .solid = if (flash) .snow else null,
    });
    return .{ @round(x), mob.y - lift - 7 };
}

pub const Lit = struct { grown: f64, hot: bool = false, cold: bool = false, end: ?usize = null };

/// a blade let out in 3 frames past its length, and out again: the core first, then the length
pub fn lit(t: usize, on: usize, off: usize) Lit {
    if (t < on) return .{ .grown = 0 };
    if (since(t, off)) |age| {
        const grown = ([_]f64{ 1, 0.95, 0.7, 0.4, 0.18 })[@min(age, 4)];
        return .{ .grown = if (age > 4) 0 else grown, .cold = true, .end = age };
    }
    const age = t - on;
    const grown = ([_]f64{ 0.35, 0.8, 1.25, 1.1, 1 })[@min(age, 4)];
    return .{ .grown = grown, .hot = age < 3 };
}

pub const Blade = struct {
    len: f64,
    // half its width from hilt to tip
    half: []const f64,
    // from the rim in, a px each
    ramp: []const Color,
    // bends the middle off the line
    bow: f64 = 0,
    flat_end: bool = false,
};

pub fn blade(c: Canvas, from: [2]f64, deg: f64, b: Blade) void {
    if (b.len < 1) return;
    const cos = @cos(deg * rad);
    const sin = @sin(deg * rad);
    const reach = b.len + 9;
    var y = @floor(from[1] - reach);
    while (y <= from[1] + reach) : (y += 1) {
        var x = @floor(from[0] - reach);
        while (x <= from[0] + reach) : (x += 1) {
            const u = (x - from[0]) * cos + (y - from[1]) * sin;
            if (u < -0.4 or u > b.len) continue;
            const part = std.math.clamp(u / b.len, 0, 1);
            const v = (y - from[1]) * cos - (x - from[0]) * sin - 4 * b.bow * part * (1 - part);
            const half = @max(0.5, profile(b.half, part));
            if (@abs(v) > half) continue;
            const side = half - @abs(v);
            const depth = if (b.flat_end) @min(side, @min(u + 0.4, b.len - u)) else side;
            const index: usize = @intFromFloat(@max(0, @trunc(depth)));
            c.put(x, y, b.ramp[@min(index, b.ramp.len - 1)]);
        }
    }
}

fn profile(points: []const f64, part: f64) f64 {
    const at = part * float(points.len - 1);
    const low: usize = @intFromFloat(@min(@trunc(at), float(points.len - 1)));
    const high = @min(low + 1, points.len - 1);
    return points[low] + (points[high] - points[low]) * (at - float(low));
}

pub fn tip(from: [2]f64, deg: f64, len: f64) [2]f64 {
    return .{ from[0] + @cos(deg * rad) * len, from[1] + @sin(deg * rad) * len };
}

pub const Side = enum { all, front, back };
pub const Sweep = struct {
    at: [2]f64,
    rx: f64,
    ry: f64,
    tilt: f64 = 0,
    a0: f64,
    a1: f64,
    thick: f64,
    bands: []const Color,
    eat: f64 = 0,
    comb: f64 = 0.12,
    blunt: bool = false,
    // a dark line along the middle: two blades in one light
    split: bool = false,
    strands: bool = false,
    side: Side = .all,
    seed: usize = 0,
    floor: f64 = ground + 1,
};

/// a cut's light on an ellipse: whole and white at its head, combed and dark at its tail
pub fn sweep(c: Canvas, s: Sweep) void {
    const cos = @cos(s.tilt * rad);
    const sin = @sin(s.tilt * rad);
    const reach = @max(s.rx, s.ry) + 1;
    const span = @abs(s.a1 - s.a0);
    const way: f64 = if (s.a1 > s.a0) 1 else -1;
    var y = @floor(s.at[1] - reach);
    while (y <= @min(s.floor, s.at[1] + reach)) : (y += 1) {
        var x = @floor(s.at[0] - reach);
        while (x <= s.at[0] + reach) : (x += 1) {
            const dx = x - s.at[0];
            const dy = y - s.at[1];
            const nx = (dx * cos + dy * sin) / s.rx;
            const ny = (dy * cos - dx * sin) / s.ry;
            if (s.side == .front and ny < 0 or s.side == .back and ny >= 0) continue;
            const rho = std.math.hypot(nx, ny);
            if (rho > 1 or rho < 0.05) continue;
            const t = @mod((std.math.atan2(ny, nx) / rad - s.a0) * way, 360) / span;
            if (t > 1) continue;
            const local = std.math.hypot(dx, dy) / rho;
            const depth = (1 - rho) * local;
            const lane: usize = @intFromFloat(@trunc(depth));
            const cut = s.eat + s.comb * noise(lane, s.seed + 7);
            if (t < cut) continue;
            const part = (t - s.eat) / (1 - s.eat);
            const point = (part - 0.9) / 0.1 * 0.5;
            const head: f64 = if (!s.blunt and part > 0.9) 1 - point else 1;
            const flat = 0.6 + 0.4 * local / @max(s.rx, s.ry);
            const grow = std.math.pow(f64, part, if (s.blunt) 1.5 else 0.8);
            const w = @max(1, s.thick * flat * head * grow);
            if (depth > w) continue;
            if (s.split and w > 4 and @abs(depth - w * 0.5) < 0.5) {
                c.put(x, y, s.bands[s.bands.len - 1]);
                continue;
            }
            var shade = depth / w * 0.72 + (1 - part) * 0.5;
            if (s.strands and lane % 3 == 2 and part < 0.85) shade += 0.22;
            if (depth > w - 1) shade = 1;
            const count = float(s.bands.len);
            c.put(x, y, s.bands[@intFromFloat(@trunc(@min(count - 1, shade * count)))]);
        }
    }
}

pub const Bits = struct {
    at: [2]f64,
    n: usize,
    seed: usize = 0,
    life: f64 = 14,
    dir: f64 = -90,
    spread: f64 = 60,
    far: f64 = 18,
    fall: f64 = 0.12,
    ramp: []const Color,
    shape: enum { sliver, chip, blade, clod } = .sliver,
    floor: f64 = ground,
};

/// drawn pieces on arcs: most of their way in the first third, then they drop and die by steps
pub fn bits(c: Canvas, age: usize, b: Bits) void {
    for (0..b.n) |k| {
        const life = b.life * (0.55 + 0.45 * noise(k + 3, b.seed));
        const part = float(age) / life;
        if (part >= 1) continue;
        const a = (b.dir + (noise(k, b.seed + 1) - 0.5) * 2 * b.spread) * rad;
        const far = b.far * (0.35 + 0.65 * noise(b.seed + 2, k));
        const go = far * (1 - std.math.pow(f64, 1 - part, 2.6));
        const drop = b.fall * float(age * age) * 0.5;
        const x = b.at[0] + @cos(a) * go;
        const y = @min(b.floor, b.at[1] + @sin(a) * go + drop);
        const color = b.ramp[@intFromFloat(@trunc(part * float(b.ramp.len)))];
        const lies = y >= b.floor;
        switch (b.shape) {
            .sliver => {
                const len = 3.6 * (1 - part);
                const down = if (lies) 0 else @sin(a) * far / life + drop * 0.16;
                const over = @cos(a) * far / life;
                const size = @max(0.1, std.math.hypot(over, down));
                c.line(x, y, x - over / size * len, y - down / size * len, &.{color});
            },
            .chip => {
                const turn = (age / 2 + k) % 4;
                c.put(x, y, color);
                c.put(x + 1, y, color);
                if (part < 0.7) c.put(x + float(turn % 2), y + 1, b.ramp[b.ramp.len - 1]);
                if (part < 0.4) c.put(x + float(turn / 2), y - 1, color);
            },
            .blade => {
                const turn = if (lies) 0 else (age / 2 + k) % 3;
                const lean = ([3][2]f64{ .{ 1, 0 }, .{ 1, -1 }, .{ 0, -1 } })[turn];
                c.put(x, y, color);
                c.put(x + lean[0], y + lean[1], color);
                if (k % 2 == 0) c.put(x - lean[0], y - lean[1], .navy);
            },
            .clod => {
                if (part > 0.85) continue;
                form_fx.oval(c, x, y, 1.6, 1.2, .wine, 1);
                c.put(x, y - 1, color);
                c.put(x + 1, y, .rust);
            },
        }
    }
}

/// dust off the ground: light above, dark below, holed at two thirds, then crumbs
pub fn dust(c: Canvas, x: f64, y: f64, age: usize, size: f64, go: f64, seed: usize) void {
    for (0..3) |k| {
        const life = 9 + float(k) * 3 + noise(seed, k) * 3;
        const part = float(age) / life;
        if (part >= 1) continue;
        const r = size * (1 - float(k) * 0.22) * (0.6 + part) * (1.2 - part * part);
        const px = x + go * (1 - (1 - part) * (1 - part)) * (1 + float(k) * 0.6);
        const py = y - r * 0.7 - part * 3 * float(k);
        if (part > 0.72) {
            for (0..4) |q| {
                const a = float(q) * 1.7 + float(k);
                c.put(px + @cos(a) * r, py + @sin(a) * r * 0.6, .sand);
            }
            continue;
        }
        form_fx.ragged(c, px, py, r, 0.8, .rust, seed + k + age / 3, 1);
        form_fx.ragged(c, px, py - 0.8, r - 0.5, 0.7, .sand, seed + k + age / 3, 1);
        if (part > 0.5) c.disc(px + 0.6, py - 0.2, r * 0.45, .green, 1);
    }
}

pub const Rays = struct { n: usize, r: f64, ramp: []const Color, fat: f64 = 0 };

/// rays round an empty middle, unequal, another set each frame
pub fn rays(c: Canvas, at: [2]f64, age: usize, how: Rays) void {
    if (age > 4) return;
    for (0..how.n) |k| {
        const a = (float(k) + noise(k, age + 5) * 0.8) / float(how.n) * std.math.tau;
        const long: f64 = if (k % 3 == age % 3) 1.9 else 1;
        const from = 2.5 + float(age) * how.r * 0.22 - how.fat;
        const len = how.r * long * (1 - float(age) * 0.2) * (0.6 + 0.4 * noise(age, k));
        const deg = a / rad;
        const wide: f64 = if (age < 2) 1.2 else 0.5;
        blade(c, .{ at[0] + @cos(a) * from, at[1] + @sin(a) * from }, deg, .{
            .len = len + how.fat,
            .half = &.{ wide + how.fat, 0.8 * wide + how.fat, 0.5 + how.fat },
            .ramp = &.{how.ramp[@min(how.ramp.len - 1, age * how.ramp.len / 4)]},
        });
    }
}

/// light on the grass alone
pub fn glow(c: Canvas, x: f64, y: f64, reach: f64) void {
    if (reach < 1) return;
    for (0..c.h) |row| for (0..c.w) |col| {
        if (c.px[row * c.w + col] != @backingInt(Color.green)) continue;
        const px = float(col);
        const py = float(row);
        const d = std.math.hypot(px - x, (py - y) * 2.4) / reach;
        if (d < 1 and Canvas.keep_at(px, py, 1.1 * (1 - d))) c.set(col, row, .lime);
    };
}

/// the body's own px at a place on the field
pub fn index_of(rig: Rig, pose: Pose, x: f64, y: f64) ?u8 {
    const hub = 10;
    const back = turned(.{ x - pose.x, y - (pose.y - pose.lift - hub) }, 4 - pose.quarter);
    const px = (if (pose.flip) -back[0] else back[0]) + rig.spec.center;
    const py = back[1] - hub + rig.spec.ground;
    const rows = rig.frames[pose.frame];
    if (px < 0 or py < 0 or py >= float(rows.len) or px >= float(rows[0].len)) return null;
    return rows[@intFromFloat(@round(py))][@intFromFloat(@round(px))];
}
