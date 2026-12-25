//! the hot arm's drawing tools: turned sprites, ramps of heat, dust, scars, the levels' particles

const std = @import("std");
const palette = @import("palette");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const kit = @import("../kit.zig");
const cyborg_drawn = @import("cyborg_drawn");
const metal = cyborg_drawn.metal;

pub const Color = palette.Color;
pub const Cast = cyborg_ideas.Cast;
pub const float = form_fx.float;
pub const noise = form_fx.noise;
pub const ground = form_fx.ground;

pub const heats = metal.heats;
pub const light = metal.light;
pub const trims = metal.trims;
pub const local = metal.local;
pub const dust = metal.dust;

/// the line round a hot shape; white iron keeps an orange rim
pub fn rim(heat: usize) Color {
    return if (heat == 3) .orange else .wine;
}

/// the colour of the first stage `now` has not passed yet, after the last one the last
pub fn stage(now: f64, ends: []const f64, colors: []const Color) Color {
    for (ends, 0..) |end, i| if (now < end) return colors[i];
    return colors[ends.len];
}

/// how many of the stages `now` has passed
pub fn stage_of(now: f64, ends: []const f64) usize {
    for (ends, 0..) |end, i| if (now < end) return i;
    return ends.len;
}

pub const Pen = struct {
    c: Canvas,
    layer: Canvas,
    // the same as the game's drawing asks for it
    scratch: *cyborg_drawn.Scratch,
    cast: Cast,
    level: usize,
    t: usize,
    lip: [2]f64 = .{ 0, 0 },

    pub fn pane(pen: Pen) Pane {
        return .{ .c = pen.c, .layer = pen.scratch, .level = pen.level, .t = pen.t };
    }
};

/// the strips' frame as the game's drawing takes the world (art/form/cyborg/iron/metal.zig)
pub const Pane = struct {
    c: Canvas,
    layer: *cyborg_drawn.Scratch,
    level: usize,
    t: usize,
    ground: f64 = form_fx.ground,
    left: f64 = 0,
    ahead: [2]f64 = .{ 1, 0 },

    pub fn glow(pane: Pane, x: f64, reach: f64, near: Color) void {
        kit.glow(pane.c, x, reach, near);
    }
};

/// a drawing in letters; the game's own (metal.zig), with the mockup's order of arguments
pub const Stamp = struct {
    rows: []const []const u8,
    pivot: [2]f64,

    pub fn put(
        stamp: Stamp,
        pen: Pen,
        at: [2]f64,
        deg: f64,
        ramp: [3]Color,
        bore: Color,
    ) void {
        const own: metal.Stamp = .{ .rows = stamp.rows, .pivot = stamp.pivot };
        own.put(pen.layer, at, deg, .{ .ramp = ramp, .bore = bore, .level = pen.level });
    }
};

pub const steam = [3]Color{ .snow, .snow, .sky };

pub const Roll = struct {
    n: usize = 5,
    aim: f64 = 0,
    fan: f64 = 30,
    far: f64 = 14,
    r: f64 = 4,
    life: f64 = 24,
    rise: f64 = 0.12,
    colors: [3]Color = dust,
};

/// clouds thrown out along `aim`, fast then hanging, grown into one lit from above; each lives
/// whole, then holes open in it
pub fn roll(c: Canvas, at: [2]f64, age: usize, seed: usize, how: Roll) void {
    const now = float(age);
    for (0..3) |step| for (0..how.n) |k| {
        const lit = 2 - step;
        const life = how.life * (0.6 + 0.4 * noise(k + seed, 5));
        if (now >= life) continue;
        const spent = now / life;
        const part = if (how.n > 1) float(k) / float(how.n - 1) * 2 - 1 else 0;
        const far = how.far * (0.1 + 0.8 * noise(k * 3 + seed, 9)) *
            (1 - std.math.pow(f64, 0.82, now + 1));
        const p = kit.polar(at, how.aim + part * how.fan, far);
        const floor = if (at[1] > ground - 3) @min(p[1], ground - 1) else p[1];
        const grown = how.r * (0.5 + 0.55 * noise(k + seed, 17)) * @min(1, 0.55 + now * 0.12);
        const r = grown * (1 - 0.3 * @max(0, spent - 0.6) / 0.4);
        const off = r * ([3]f64{ 0.5, 0.18, 0 })[lit];
        const size = r * ([3]f64{ 0.34, 0.8, 1 })[lit];
        const x = p[0] - off * 0.7;
        const y = floor - now * how.rise - off;
        var dy = -@ceil(size);
        while (dy <= size) : (dy += 1) {
            var dx = -@ceil(size);
            while (dx <= size) : (dx += 1) {
                if (dx * dx + dy * dy > size * size + 0.4 or y + dy > ground + 1) continue;
                const gx: usize = @intFromFloat(@abs(@trunc((x + dx) / 2)));
                const gy: usize = @intFromFloat(@abs(@trunc((y + dy) / 2)));
                if (spent > 0.38 and noise(gx, gy + 31) < (spent - 0.38) * 1.8) continue;
                c.put(x + dx, y + dy, how.colors[lit]);
            }
        }
    };
}

/// the grass burnt along the ground; `left` 1 to 0
pub fn scar(c: Canvas, x0: f64, x1: f64, rows: usize, left: f64, colors: [2]Color) void {
    metal.scar(c, x0, x1, ground, .{ .rows = rows, .left = left, .colors = colors });
}

pub const Motes = metal.Motes;

/// the blast's colours: a cold core only blows powder
pub fn blast(heat: usize) [3]Color {
    return if (heat == 0) .{ .wine, .rust, .orange } else heats[heat];
}

/// what flies off the hot thing
pub fn motes(pen: Pen, at: [2]f64, age: usize, seed: usize, how: Motes) void {
    metal.motes(pen.pane(), at, age, seed, how);
}

pub fn comb(pen: Pen, at: [2]f64, deg: f64, long: f64, half: f64, ramp: [3]Color) void {
    metal.comb(pen.pane(), at, deg, long, half, ramp);
}

pub fn smoke(c: Canvas, at: [2]f64, t: usize, strong: f64) void {
    metal.smoke(c, at, t, strong);
}

/// a drawing with the life gone out of it
pub fn darkened(c: Canvas, from: Canvas) void {
    for (c.px, from.px) |*to, index| {
        if (index != 0) to.* = @backingInt(metal.spent[index]);
    }
    @memset(from.px, 0);
}
