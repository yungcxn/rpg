//! a rocket on its way: the drawn body, its flame, the braid of smoke it leaves

const std = @import("std");
const palette = @import("palette");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");

const Color = palette.Color;
const float = form_fx.float;
const noise = form_fx.noise;
pub const frames = cyborg_ideas.frames;

/// an empty canvas to build a shape on before it is laid over the strip
pub fn blank(arena: std.mem.Allocator, c: Canvas) !Canvas {
    const px = try arena.alloc(u8, c.px.len);
    @memset(px, 0);
    return .{ .w = c.w, .h = c.h, .px = px };
}

pub fn lay(c: Canvas, over: Canvas) void {
    for (c.px, over.px) |*under, index| {
        if (index != 0) under.* = index;
    }
}

/// laid with a dark edge round its shape
pub fn lay_edged(c: Canvas, over: Canvas, edge: Color) void {
    for (0..c.h) |y| for (0..c.w) |x| {
        const i = y * c.w + x;
        if (over.px[i] != 0) {
            c.px[i] = over.px[i];
            continue;
        }
        const near = (x > 0 and over.px[i - 1] != 0) or
            (x + 1 < c.w and over.px[i + 1] != 0) or
            (y > 0 and over.px[i - c.w] != 0) or
            (y + 1 < c.h and over.px[i + c.w] != 0);
        if (near) c.set(x, y, edge);
    };
}

pub fn erase(c: Canvas, x: f64, y: f64, r: f64) void {
    for (0..c.h) |row| for (0..c.w) |column| {
        if (std.math.hypot(float(column) - x, float(row) - y) > r) continue;
        c.px[row * c.w + column] = 0;
    };
}

pub fn curve(a: [2]f64, b: [2]f64, c: [2]f64, u: f64) [2]f64 {
    const v = 1 - u;
    return .{
        v * v * a[0] + 2 * u * v * b[0] + u * u * c[0],
        v * v * a[1] + 2 * u * v * b[1] + u * u * c[1],
    };
}

/// a spot of the way flown: where, square to the way, how far along, when passed
pub const Spot = struct { at: [2]f64, side: [2]f64, run: f64, born: f64 };

pub const Shot = struct {
    born: usize,
    // cold before, burning from here
    lit: usize,
    hit: usize,
    // the blast, at once or after what the take does first
    bang: usize,
    target: usize,
    at: [frames][2]f64 = @splat(.{ 0, 0 }),
    deg: [frames]f64 = @splat(0),
    way: []const Spot = &.{},

    pub fn alive(shot: *const Shot, t: usize) bool {
        return t >= shot.born and t < shot.hit;
    }

    pub fn long(shot: *const Shot) f64 {
        return if (shot.way.len == 0) 0 else shot.way[shot.way.len - 1].run;
    }

    /// how much of the way lies behind its nozzle
    pub fn flown(shot: *const Shot, t: usize, tail: f64) f64 {
        if (t <= shot.lit) return 0;
        if (t >= shot.hit) return shot.long();
        var last: f64 = 0;
        for (shot.way) |spot| {
            if (spot.born <= float(t)) last = spot.run;
        }
        return last - tail;
    }

    /// the spot at `run` along the way
    pub fn spot_at(shot: *const Shot, run: f64) Spot {
        for (shot.way) |spot| {
            if (spot.run >= run) return spot;
        }
        return shot.way[shot.way.len - 1];
    }

    /// from the hang up over the top and down on the goal; it is lit so that it hits at `hit`
    pub fn fly(shot: *Shot, arena: std.mem.Allocator, top: [2]f64, goal: [2]f64) !void {
        const from = shot.at[shot.lit];
        const half = 300;
        const way = try arena.alloc(Spot, 2 * half);
        const pace: Pace = .of(from, top, goal);
        const start = float(shot.hit) - pace.climb - pace.fall;
        const bends = [2][3][2]f64{
            .{ from, .{ (from[0] + top[0]) / 2, top[1] }, top },
            .{ top, .{ goal[0] - (goal[0] - top[0]) * 0.25, top[1] }, goal },
        };
        var run: f64 = 0;
        var was = from;
        for (way, 0..) |*spot, i| {
            const bend = bends[i / half];
            const u = float(i % half) / float(half - 1);
            const at = curve(bend[0], bend[1], bend[2], u);
            const v = 1 - u;
            const dx = v * (bend[1][0] - bend[0][0]) + u * (bend[2][0] - bend[1][0]);
            const dy = v * (bend[1][1] - bend[0][1]) + u * (bend[2][1] - bend[1][1]);
            const far = std.math.hypot(dx, dy);
            run += std.math.hypot(at[0] - was[0], at[1] - was[1]);
            was = at;
            spot.* = .{
                .at = at,
                .side = if (far > 0.0001) .{ -dy / far, dx / far } else way[i -| 1].side,
                .run = run,
                .born = start + pace.when(run),
            };
        }
        shot.way = way;
        for (shot.lit + 1..@min(frames, shot.hit + 1)) |t| {
            const flown_by = pace.run_at(float(t) - start);
            shot.at[t] = shot.spot_at(flown_by).at;
            // the nose tips over before the body falls after it
            const side = shot.spot_at(@min(run, flown_by + nose_ahead)).side;
            const aim = std.math.radiansToDegrees(std.math.atan2(-side[0], side[1]));
            const turn = @mod(aim - shot.deg[t - 1] + 180, 360) - 180;
            shot.deg[t] = shot.deg[t - 1] + std.math.clamp(turn, -most_turn, most_turn);
        }
    }

    /// the px it moved in the last frame
    pub fn speed(shot: *const Shot, t: usize) f64 {
        if (t <= shot.lit) return 0;
        const was = shot.at[t - 1];
        return std.math.hypot(shot.at[t][0] - was[0], shot.at[t][1] - was[1]);
    }
};

const nose_ahead = 4;
// degrees a frame
const most_turn = 26;

/// up slow, slower over the top, then it falls: the time comes from the length of the way
pub const Pace = struct {
    climb: f64,
    fall: f64,
    up: f64,
    down: f64,

    pub fn of(from: [2]f64, top: [2]f64, goal: [2]f64) Pace {
        const corner = [2]f64{ goal[0] - (goal[0] - top[0]) * 0.25, top[1] };
        const up = length(from, .{ (from[0] + top[0]) / 2, top[1] }, top);
        const down = length(top, corner, goal);
        return .{
            .climb = @max(4, @round(up / 7.8)),
            .fall = @max(4, @round(@sqrt(down) * 0.82)),
            .up = up,
            .down = down,
        };
    }

    fn run_at(pace: Pace, time: f64) f64 {
        if (time <= pace.climb) {
            const u = @max(0, time / pace.climb);
            return pace.up * (0.25 * u + 0.75 * u * u * (3 - 2 * u));
        }
        const u = @min(1, (time - pace.climb) / pace.fall);
        return pace.up + pace.down * std.math.pow(f64, u, 2.1);
    }

    fn when(pace: Pace, run: f64) f64 {
        var low: f64 = 0;
        var high = pace.climb + pace.fall;
        for (0..24) |_| {
            const mid = (low + high) / 2;
            if (pace.run_at(mid) < run) low = mid else high = mid;
        }
        return high;
    }
};

fn length(a: [2]f64, b: [2]f64, c: [2]f64) f64 {
    var sum: f64 = 0;
    var was = a;
    for (1..300) |i| {
        const at = curve(a, b, c, float(i) / 299);
        sum += std.math.hypot(at[0] - was[0], at[1] - was[1]);
        was = at;
    }
    return sum;
}

pub const Look = struct {
    long: f64,
    half: f64,
    // the length of the nose's taper
    nose: f64,
    fin: f64,
    hull: [2]Color = .{ .pink, .purple },
    tip: Color = .sand,
    band: ?Color = null,
    vane: Color = .purple,
};

const step_deg = 22.5;
// how far the vanes sweep back past the tail
const sweep = 1;

/// the body at one of 16 headings, inked round
pub fn rocket(c: Canvas, look: Look, at: [2]f64, deg: f64) void {
    const a = std.math.degreesToRadians(@round(deg / step_deg) * step_deg);
    shape(c, look, at, a);
}

/// a fin of the back: a small rocket still in its rail, at any angle
pub fn shape(c: Canvas, look: Look, at: [2]f64, a: f64) void {
    const cx = @round(at[0]);
    const cy = @round(at[1]);
    var y: f64 = -10;
    while (y <= 10) : (y += 1) {
        var x: f64 = -10;
        while (x <= 10) : (x += 1) {
            if (body_px(look, a, x, y)) |color| {
                c.put(cx + x, cy + y, color);
                continue;
            }
            const rim = for ([4][2]f64{ .{ 1, 0 }, .{ -1, 0 }, .{ 0, 1 }, .{ 0, -1 } }) |d| {
                if (body_px(look, a, x + d[0], y + d[1]) != null) break true;
            } else false;
            if (rim) c.put(cx + x, cy + y, .ink);
        }
    }
}

fn body_px(look: Look, a: f64, x: f64, y: f64) ?Color {
    const u = x * @cos(a) + y * @sin(a) + look.long / 2;
    const v = -x * @sin(a) + y * @cos(a);
    if (u > -0.3 and u < look.long) {
        const taper = @min(1, (look.long - u) / look.nose);
        if (@abs(v) <= look.half * @sqrt(@max(0, taper)) + 0.05) {
            if (look.long - u < look.nose * 0.8) return look.tip;
            if (look.band) |band| {
                const near = look.long * 0.55;
                if (u >= near - 0.9 and u < near + 0.5) return band;
            }
            // the light comes from above, whichever way it flies
            const steep = @abs(@cos(a)) < 0.3;
            const upright = if (@cos(a) > 0) v else -v;
            const above = if (steep) x else upright;
            return if (above < 0.4) look.hull[0] else look.hull[1];
        }
    }
    if (look.fin <= 0) return null;
    const back = look.fin * 1.1 + sweep;
    if (u > -sweep - 0.4 and u < back - sweep) {
        const wide = look.half + look.fin * (1 - (u + sweep) / back);
        if (@abs(v) <= wide and @abs(v) > look.half - 0.5) return look.vane;
    }
    return null;
}

/// wide and white, thin and coloured, never a smooth change
pub fn flame(
    c: Canvas,
    look: Look,
    at: [2]f64,
    deg: f64,
    k: usize,
    big: f64,
    ramp: []const Color,
) void {
    const beats = [4][2]f64{ .{ 1.5, 0.75 }, .{ 0.8, 1.1 }, .{ 1.6, 1.4 }, .{ 1.0, 0.9 } };
    const beat = beats[k % 4];
    const a = std.math.degreesToRadians(@round(deg / step_deg) * step_deg);
    const wide = beat[0] * (0.5 + big * 0.5);
    const long = beat[1] * 6 * big;
    const white = k % 2 == 0;
    var y: f64 = -24;
    while (y <= 24) : (y += 1) {
        var x: f64 = -24;
        while (x <= 24) : (x += 1) {
            const u = -(x * @cos(a) + y * @sin(a)) - look.long / 2;
            const v = -x * @sin(a) + y * @cos(a);
            if (u < 0 or u > long) continue;
            const part = u / long;
            const row: usize = @intFromFloat(@round(@abs(v) + 40 * @as(f64, if (v < 0) 1 else 0)));
            const torn = noise(row, k) * 0.45;
            if (part > 1 - torn * @min(1, @abs(v) + 0.3)) continue;
            const half = wide * @sqrt(1 - part) + 0.35;
            if (@abs(v) > half) continue;
            const hot = part * 2.2 + @abs(v) / half * 0.8 + @as(f64, if (white) 0 else 0.6);
            const pick: usize = @intFromFloat(@min(float(ramp.len - 1), @max(0, hot)));
            c.put(@round(at[0]) + x, @round(at[1]) + y, ramp[pick]);
        }
    }
}

/// a colour a strand, so the braid can be read: light, body, shade
pub const ropes = [3][3]Color{
    .{ .snow, .sky, .blue },
    .{ .sand, .orange, .rust },
    .{ .peach, .pink, .purple },
};

/// three are told apart by one light and one dark each, no white
const plaited = [3][2]Color{ .{ .sky, .blue }, .{ .sand, .orange }, .{ .pink, .purple } };

pub const Braid = struct {
    strands: usize,
    life: f64,
    seed: usize,
    // of the way: nothing is left before `from`, nothing after `upto`
    from: f64 = 0,
    upto: f64 = 9999,
    // 1 lies as flown, less is drawn tight
    slack: f64 = 1,
};

const wave = [3]f64{ 30, 17, 32 };
const swing = [3]f64{ 1.1, 2.3, 2.7 };

pub fn off_of(strands: usize, strand: usize, run: f64) [2]f64 {
    const n = strands - 1;
    const turn = run / wave[n] * std.math.tau +
        float(strand) * std.math.tau / float(strands);
    // two are twisted, three are plaited: over and under twice a turn
    const depth = if (strands == 3) @sin(2 * turn + 0.6) else @cos(turn);
    return .{ @sin(turn) * swing[n], depth };
}

/// strands wound round the way flown: tied at the nozzle, open behind it, undone from the tail
pub fn braid(
    arena: std.mem.Allocator,
    c: Canvas,
    shot: *const Shot,
    t: usize,
    how: Braid,
    tail: f64,
) !void {
    if (t <= shot.lit) return;
    const whole = @min(shot.flown(t, tail), how.upto);
    const layer = try blank(arena, c);
    const whose = try arena.alloc(u8, c.px.len);
    @memset(whose, 0);
    for ([2]bool{ false, true }) |front| for (0..how.strands) |strand| {
        for (shot.way) |spot| {
            if (spot.run > whole or spot.run < how.from) continue;
            const age = float(t) - spot.born;
            const old = age / how.life;
            const cell: usize = @intFromFloat(spot.run / 5);
            const frayed = (noise(cell * 3 + strand, how.seed) - 0.5) * 0.28;
            if (old + frayed > 1) continue;
            const off = off_of(how.strands, strand, spot.run);
            if ((off[1] > 0) != front) continue;
            const tied = if (t < shot.hit) @min(1, (whole - spot.run) / 7) else 1;
            const undone = 1 + 0.5 * @max(0, old - 0.55);
            const far = off[0] * tied * undone * how.slack;
            const x = @round(spot.at[0] + spot.side[0] * far);
            const y = @round(spot.at[1] + spot.side[1] * far - age * 0.05);
            if (x < 1 or y < 1 or x >= float(c.w - 1) or y >= float(c.h - 1)) continue;
            const tones = ropes[strand];
            const step: usize = @as(usize, if (front) 0 else 1) +
                @as(usize, if (old + frayed > 0.72) 1 else 0);
            const worn: Color = if (how.strands == 3)
                plaited[strand][@min(1, step)]
            else
                tones[@min(2, step)];
            const cooled: Color = if (age < 1.7) .sand else worn;
            const color: Color = if (age < 0.9) .snow else cooled;
            const i = @as(usize, @intFromFloat(y)) * c.w + @as(usize, @intFromFloat(x));
            const id: u8 = @intCast(strand + 1);
            // the one on top cuts a gap into the one below, three lie too close
            const cuts = front and how.strands == 2;
            if (cuts) for ([4]usize{ i - 1, i + 1, i - c.w, i + c.w }) |next| {
                if (whose[next] != 0 and whose[next] != id) layer.px[next] = 0;
            };
            layer.px[i] = @backingInt(color);
            whose[i] = id;
            const thick = how.strands < 3 and front and old + frayed < 0.6 and tied > 0.6;
            const under = i + c.w;
            if (thick and whose[under] != id) {
                layer.px[under] = @backingInt(tones[if (age < 1.7) 1 else 2]);
                whose[under] = id;
            }
        }
    };
    lay(c, layer);
}

/// the kick off his back: a dark cough of torn smoke
pub fn cough(c: Canvas, at: [2]f64, deg: f64, age: usize, big: f64, seed: usize) void {
    if (age > 9) return;
    const tones = [4]Color{ .snow, .sky, .blue, .navy };
    const a = std.math.degreesToRadians(deg);
    const k = float(age);
    for (0..5) |i| {
        const spread = (float(i) - 2) * 0.45;
        const far = (2 + k * 1.5 - k * k * 0.07) * big * (0.7 + 0.6 * noise(i, seed));
        const x = at[0] + @cos(a + spread) * far;
        const y = at[1] + @sin(a + spread) * far - k * 0.15;
        const r = (1.8 - k * 0.17) * big;
        if (r < 0.5) continue;
        c.disc(x, y, r + 0.9, tones[3], 1);
        c.disc(x, y, r, if (age < 5) tones[1] else tones[2], 1);
        if (age < 6) c.disc(x - 0.4, y - 0.5, r * 0.55, tones[0], 1);
    }
}
