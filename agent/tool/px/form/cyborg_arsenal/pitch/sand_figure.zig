//! the pitch in the ground: the pattern pressed into the grass, its rim, the teeth

const std = @import("std");
const palette = @import("palette");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const kit = @import("../kit.zig");
const overtone = @import("overtone.zig");

const float = form_fx.float;
const ground = form_fx.ground;
const since = cyborg_ideas.since;
const Color = palette.Color;
const part = overtone.part;
const torn = overtone.torn;
const pi = std.math.pi;

fn cell(at: f64) f64 {
    return @floor(at + 0.5);
}

pub fn turf(c: Canvas, x: f64, y: f64, color: Color) void {
    const index = c.index_at(x, y) orelse return;
    for ([_]Color{ .green, .lime, .navy }) |own| if (index == @backingInt(own)) {
        return c.put(x, y, color);
    };
}

pub const Figure = struct {
    level: usize,
    mode: [2]f64 = .{ 1, 2 },
    grown: f64 = 1,
    gone: f64 = 0,
    hot: bool = false,
    rx: f64 = 44,
    ry: f64 = 21,
    // where foes stand: the lines under them light up
    under: []const f64 = &.{},
    // how high the needles stand out of the still lines
    raised: f64 = 0,
    // the wave that has just gone in: its finer pattern runs out over the one before
    front: f64 = 1,
    before: ?[2]f64 = null,
    // where the waves went in, off the middle: from there it runs out
    source: f64 = 0,
    // once the teeth stand the lines go out
    dark: bool = false,
};

fn still(mode: [2]f64, u: f64, v: f64) f64 {
    return @cos(mode[0] * pi * u) * @cos(mode[1] * pi * v) +
        @cos(mode[1] * pi * u) * @cos(mode[0] * pi * v);
}

/// the tone pressed into the grass: the blades lie in bands along the lines that do not move, with
/// a bright ridge; between them the grass dances in dots
pub fn figure(c: Canvas, at: [2]f64, t: usize, how: Figure) void {
    // seen from where the waves went in the far rim is this much further off
    const spread = 1 + @abs(how.source) / how.rx;
    const rx = if (how.source == 0) how.rx * how.grown else how.rx;
    const ry = if (how.source == 0) how.ry * how.grown else how.ry;
    const voice = overtone.voices[how.level - 1];
    var y = -ry;
    while (y <= ry) : (y += 1) {
        var x = -rx;
        while (x <= rx) : (x += 1) {
            const far = std.math.hypot(x / rx, y / ry);
            if (far > 1 or torn(x, y, 4, how.gone)) continue;
            const runs = @sin(far * 11 - float(t) * 0.55) > 0.35;
            const u = x / how.rx;
            const v = y / how.ry;
            const run = std.math.hypot(u - how.source / how.rx, v) / spread;
            if (run > how.grown) continue;
            const reached = how.front - run;
            const mode = if (reached < 0) how.before orelse continue else how.mode;
            const f = still(mode, u, v);
            const slope = std.math.hypot(
                still(mode, u + 0.5 / how.rx, v) - still(mode, u - 0.5 / how.rx, v),
                still(mode, u, v + 0.5 / how.ry) - still(mode, u, v - 0.5 / how.ry),
            );
            const off = @min(@abs(f) / @max(0.03, slope), (1 - far) * ry);
            const px = cell(at[0] + x);
            const py = cell(at[1] + y);
            if (how.front < 1 and reached >= 0 and reached < 0.06) {
                turf(c, px, py, if (reached < 0.03) .snow else voice.light);
            } else if (how.dark) {
                if (off < 0.75) turf(c, px, py, .navy);
            } else if (off < 0.75) {
                const near = for (how.under) |foot| {
                    if (@abs(foot - px) < 13) break true;
                } else false;
                const calm_line: Color = if (near) .sand else .lime;
                const lit = if (how.level > 1 and runs) voice.rim else calm_line;
                turf(c, px, py, if (how.hot) .snow else lit);
            } else if (off < 2.1) {
                const valley = if (how.level > 1 and runs) voice.low else .navy;
                turf(c, px, py, if (how.hot) voice.rim else valley);
            } else if (@abs(f) > 0.75 and @mod(px + py * 2 + float(t / 4 % 2) * 2, 4) == 0) {
                turf(c, px, py, .navy);
            }
        }
    }
}

/// the still lines standing: cut stones, tallest in the middle of the figure, none before a foe
pub fn needles(c: Canvas, at: [2]f64, how: Figure) void {
    var row: f64 = -2;
    while (row <= 2) : (row += 1) {
        var column: f64 = -7;
        while (column <= 7) : (column += 1) {
            const own = form_fx.noise(@intFromFloat(column + 20), @intFromFloat(row + 9));
            const x = column * 9 + @mod(row, 2) * 4.5 + own * 2;
            const y = row * 7;
            const far = std.math.hypot(x / how.rx, y / how.ry);
            const px = @round(at[0] + x);
            const high = @round(how.raised * (0.5 + 0.7 * own) * (1.1 - 0.4 * far));
            const hides = for (how.under) |foot| {
                if (@abs(foot - px) < 15) break true;
            } else false;
            const gap = form_fx.noise(@intFromFloat(column + 40), @intFromFloat(row + 3)) < 0.3;
            if (far > 1 or high < 3 or hides or gap) continue;
            tooth(c, .{ px, @round(at[1] + y) }, high, (own - 0.5) * 5);
        }
    }
}

// a white face, a violet face, the point leaning
fn tooth(c: Canvas, foot: [2]f64, high: f64, lean: f64) void {
    var up: f64 = 0;
    while (up <= high) : (up += 1) {
        const full = if (up < high * 0.3) 0.7 + up / high else 1.43 * (1 - up / high);
        const wide = @ceil(2.2 * full);
        const x = foot[0] + @round(lean * up / high);
        var off = -wide - 1;
        while (off <= wide + 1) : (off += 1) c.put(x + off, foot[1] - up, tone: {
            if (@abs(off) > wide) break :tone if (up > high - 1) .clear else .navy;
            if (up > high - 2 or off == -wide) break :tone .snow;
            if (off < 0) break :tone if (up > high * 0.4) .snow else .pink;
            break :tone if (off == 0 and up > high * 0.4) .pink else .purple;
        });
    }
}

/// the second level's edge: a low wall of standing ripples, one half behind the foes, one before
pub fn wall(c: Canvas, at: [2]f64, t: usize, how: Figure, front: bool) void {
    const rx = how.rx * how.grown;
    const ry = how.ry * how.grown;
    const high = (if (how.hot) @as(f64, 8) else 5) * how.grown * (1 - how.gone);
    if (high < 2) return;
    const steps: usize = @intFromFloat(rx * 9);
    for (0..steps) |s| {
        const a = float(s) / float(steps) * pi * 2;
        if ((@sin(a) >= 0) != front) continue;
        const x = cell(at[0] + @cos(a) * rx);
        const foot = cell(at[1] + @sin(a) * ry);
        const swell = @sin(a * 15 - float(t) * 0.7);
        if (swell < -0.25) continue;
        const top = @round(high * (0.4 + 0.6 * swell));
        var up: f64 = 0;
        while (up <= top) : (up += 1) {
            const body: Color = if (up < top * 0.5) .blue else .sky;
            c.put(x, foot - up, if (up == top) .snow else body);
        }
    }
}

/// struck without a tone: nothing rings, a low roll of dust and pressed grass runs out and dies
pub fn thud(c: Canvas, at: [2]f64, age: usize) void {
    if (age > 20) return;
    const far = 25 * (1 - std.math.pow(f64, 0.82, float(age + 1)));
    for ([_]f64{ -1, 1 }) |side| for ([_]f64{ 0, 6 }, 0..) |back, k| {
        const x = at[0] + side * @max(4, far - back);
        kit.puff(c, x, at[1] + float(k) * 3 - 1, 3.6 - float(k), age, 20, k + 2);
        turf(c, x + side * 5, at[1] + 1, .navy);
        turf(c, x + side * 6, at[1] + 2, .navy);
    };
}
