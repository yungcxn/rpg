//! the cyborg's loose wheel from every side: cold steel to white, another one a level

const std = @import("std");
const palette = @import("palette");
const trig = @import("engine:trig.zig");
const cyborg_ink = @import("../ink.zig");

const Color = palette.Color;
const float = cyborg_ink.float;

pub const radius = 7;
/// px of the hub over the line its rim stands on
pub fn hub_up(level: usize) f64 {
    return if (level == 2) radius else radius - 1;
}

pub const Look = struct {
    level: usize = 0,
    heat: f64 = 0,
    fast: bool = true,
    rx: f64 = radius,
    ry: f64 = radius,
    slope: f64 = 0,
    wall: [2]f64 = .{ -2, 0 },
    back: bool = false,
};

pub const flat: Look = .{ .rx = 8, .ry = 3.4, .wall = .{ 0, 3 } };

// steel, orange, yellow, white: lit side, body, shadow of the rim; the dark between the spokes
const rim_light = [4]Color{ .snow, .sand, .snow, .snow };
const rim_body = [4]Color{ .sky, .orange, .sand, .snow };
const rim_dark = [4]Color{ .blue, .rust, .orange, .sand };
const inner = [4]Color{ .navy, .wine, .wine, .rust };
const spoke_lit = [4]Color{ .sky, .orange, .sand, .snow };
const spoke_dark = [4]Color{ .blue, .rust, .orange, .sand };

/// the level's own colours, light to dark: brass, crimson, the blue of an arc
pub const accents = [3][4]Color{
    .{ .snow, .sand, .orange, .rust },
    .{ .snow, .pink, .red, .wine },
    .{ .snow, .sky, .blue, .navy },
};

/// a fast one turns 20 degrees a frame, so that its five spokes never seem to stand or run back
pub fn turning(pen: anytype, place_at: [2]f64, t: usize, look: Look) void {
    const at = [2]f64{ @round(place_at[0]), @round(place_at[1]) };
    const warm: usize = @intFromFloat(std.math.clamp(look.heat, 0, 3));
    const tau = std.math.tau;
    const turn = if (look.fast) float(t) * tau / 18.0 else float(t / 2 % 6) * tau / 30.0;
    const deep: usize = @intFromFloat(@max(@abs(look.wall[0]), @abs(look.wall[1])));
    for (0..deep) |k| {
        const u = float(deep - k) / float(deep);
        side(pen, .{ at[0] + look.wall[0] * u, at[1] + look.wall[1] * u }, t, look, warm, k);
    }
    face(pen, at, turn, look, warm);
}

fn reach(look: Look, a: f64) f64 {
    const teeth = teeth_of(look.level);
    const part = cyborg_ink.wrap(a, std.math.tau / teeth) / (std.math.tau / teeth);
    return look.rx + switch (look.level) {
        // studs, saw teeth, long raked blades
        0 => @as(f64, if (part < 0.42) 2.1 else 0),
        1 => 3.2 * part,
        else => 4.8 * part * part,
    };
}

fn teeth_of(level: usize) f64 {
    return switch (level) {
        0 => 9,
        1 => 8,
        else => 6,
    };
}

fn side(pen: anytype, at: [2]f64, t: usize, look: Look, warm: usize, k: usize) void {
    var dy = -look.ry;
    while (dy <= look.ry) : (dy += 1) {
        const half = look.rx * @sqrt(@max(0, 1 - dy * dy / (look.ry * look.ry)));
        var dx = -@round(half);
        while (dx <= half) : (dx += 1) {
            const along = if (look.wall[0] != 0) dy + 20 else dx + 20;
            const block = (@as(usize, @intFromFloat(along)) + t * 2) % 4 < 2;
            const cold: Color = if (block) .navy else .blue;
            const tone = if (warm > 0) rim_dark[warm - 1] else cold;
            const own: Color = if (k == 0 and block) .navy else tone;
            pen.put(at[0] + dx, at[1] + dy + look.slope * dx, own);
        }
    }
}

fn face(pen: anytype, at: [2]f64, turn: f64, look: Look, warm: usize) void {
    const wide = look.rx + 4;
    const squash = look.rx / look.ry;
    const way: f64 = if (look.back) -1 else 1;
    var dy: f64 = -@round(look.ry + 4 / squash + @abs(look.slope) * wide);
    const bottom = -dy;
    while (dy <= bottom) : (dy += 1) {
        var dx: f64 = -wide;
        while (dx <= wide) : (dx += 1) {
            const v = (dy - look.slope * dx) * squash;
            const d = trig.hypot(dx, v);
            const a = trig.atan2(v, dx * way) - turn;
            if (d > reach(look, a)) continue;
            const slot = warm > 0 and in_slot(.{ dx * way, v }, turn);
            const tone = if (slot) inner[warm] else tone_at(look, warm, d, a, (dx + v) / look.rx);
            pen.put(at[0] + dx, at[1] + dy, tone);
        }
    }
}

const slots = 6;

/// hot, the wheel shows six even slots: spokes that thin make a face of the glow
fn in_slot(p: [2]f64, turn: f64) bool {
    for (0..slots) |k| {
        const a = turn + float(k) * std.math.tau / slots;
        const x = @round(trig.cos(a) * 3.9 - 0.5);
        const y = @round(trig.sin(a) * 3.9 - 0.5);
        if ((p[0] == x or p[0] == x + 1) and (p[1] == y or p[1] == y + 1)) return true;
    }
    return false;
}

fn tone_at(look: Look, warm: usize, d: f64, a: f64, shade: f64) Color {
    const accent = accents[look.level];
    if (d > look.rx) {
        // the teeth are steel, their tips wear the level's colour
        if (look.level > 0 and d < look.rx + 1.3) return rim_body[warm];
        return if (shade < 0.4) accent[1] else accent[2];
    }
    const rim: f64 = if (look.level == 2) 1.8 else 2.1;
    if (d > look.rx - rim) {
        // a glint that runs round tells the turn
        if (look.fast and cyborg_ink.wrap(a, std.math.tau / 2.0) < 0.5) return .snow;
        if (shade < -0.95) return rim_light[warm];
        return if (shade < 0.3) rim_body[warm] else rim_dark[warm];
    }
    if (d < 1.3) return .snow;
    if (d < 2.4) return if (shade < 0.1) .sand else .orange;
    // level 3 rakes its spokes as it rakes its blades
    const rake: f64 = if (look.level == 2) 0.16 * d else 0;
    const spoke = cyborg_ink.wrap(a + rake, std.math.tau / 5.0);
    const near = @min(spoke, std.math.tau / 5.0 - spoke) * d;
    if (near < 0.8 or warm > 0) return if (shade < 0.2) spoke_lit[warm] else spoke_dark[warm];
    return inner[warm];
}

/// seen on its tread as it rolls down the screen, or up it: `toward` 1 or -1; rows of teeth run
/// over it, closer at its ends
pub fn on_tread(pen: anytype, place_at: [2]f64, t: usize, look: Look, toward: f64) void {
    const at = [2]f64{ @round(place_at[0]), @round(place_at[1]) };
    const warm: usize = @intFromFloat(std.math.clamp(look.heat, 0, 3));
    const accent = accents[look.level];
    const each = std.math.tau / teeth_of(look.level);
    const turn = toward * if (look.fast) float(t) * std.math.tau / 18.0 else 0;
    const tall: f64 = radius;
    const juts = ([3]f64{ 2, 3, 4 })[look.level];
    var dy = -tall;
    while (dy <= tall) : (dy += 1) {
        const s = dy / (tall + 0.5);
        const phi = trig.atan2(s, @sqrt(1 - s * s));
        const row = cyborg_ink.wrap(phi - turn, each) / each;
        const glint = look.fast and cyborg_ink.wrap(phi - turn, std.math.tau / 2.0) < 0.24;
        const body_half: f64 = if (@abs(dy) > tall - 1) 2 else 3;
        // a row of teeth stands out at both sides
        const jut = row < 0.42 and @abs(dy) < tall - 1;
        const half = body_half + @as(f64, if (jut) 2 else 0);
        var dx = -half;
        while (dx <= half) : (dx += 1) {
            const shade = (dx + dy) / tall;
            const tooth = row < 0.42 and (jut or @abs(dx) < half);
            const steel = if (shade < 0.2) rim_body[warm] else rim_dark[warm];
            const lit = if (dx == -half and dy < 3) rim_light[warm] else steel;
            const groove = !tooth and @abs(dx) < half and row > 0.8;
            const tone = pick: {
                if (glint and @abs(dx) < 2) break :pick Color.snow;
                if (tooth) break :pick if (shade < 0.4) accent[1] else accent[2];
                break :pick if (groove) inner[warm] else lit;
            };
            pen.put(at[0] + dx, at[1] + dy, tone);
        }
    }
    // the teeth past its ends
    for ([2]f64{ -1, 1 }) |end| {
        const row = cyborg_ink.wrap(end * std.math.pi / 2.0 - turn, each) / each;
        const long = @round(juts * (1 - row));
        var out: f64 = 1;
        while (out <= long) : (out += 1) {
            const half: f64 = if (out < long) 1 else 0;
            var dx = -half;
            while (dx <= half) : (dx += 1) {
                const tone = accent[if (end < 0) 1 else 2];
                pen.put(at[0] + dx, at[1] + end * (tall + out), tone);
            }
        }
    }
}
