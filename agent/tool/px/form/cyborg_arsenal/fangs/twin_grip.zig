//! blades, sweeps, debris and keyed poses (a copy of the old sets' tools)

const std = @import("std");
const palette = @import("palette");
const art = @import("art");
const ease = @import("engine:ease.zig");
const Canvas = @import("../../Canvas.zig");
const FormRig = @import("../../Rig.zig");
const form_fx = @import("../../fx.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const turned_head = @import("turned_head.zig");

pub const Cast = cyborg_ideas.Cast;
pub const is = cyborg_ideas.is;
pub const since = cyborg_ideas.since;
pub const float = form_fx.float;
pub const noise = form_fx.noise;
pub const ground = form_fx.ground;
pub const Color = palette.Color;
const frames = cyborg_ideas.frames;
const rad = std.math.pi / 180.0;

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
    // the weapon's angle
    deg: ?f64 = null,
    flip: bool = false,
    quarter: u8 = 0,
    out: ?ease.Curve = null,
    // the hands without their fang
    bare: Bare = .none,
};
pub const Bare = enum { none, right, left, both };

pub const Pose = struct {
    move: []const u8,
    frame: u8,
    x: f64,
    y: f64,
    lift: f64,
    deg: f64,
    flip: bool,
    quarter: u8,
    bare: Bare,
    key: usize,
    age: usize,
};

pub fn plan(start: [2]f64, deg: f64, keys: []const Key) [frames]Pose {
    var out: [frames]Pose = undefined;
    var from = [4]f64{ start[0], start[1], 0, deg };
    var t: usize = 0;
    for (0..frames) |_| {
        if (t >= frames) break;
        for (keys, 0..) |key, index| {
            const to = [4]f64{
                key.x orelse from[0],
                key.y orelse from[1],
                key.lift orelse from[2],
                key.deg orelse from[3],
            };
            for (0..key.hold) |age| {
                if (t >= frames) return out;
                const part = float(age + 1) / float(key.hold);
                const u = if (key.out) |curve| ease.out(curve, part) else part;
                var at: [4]f64 = undefined;
                for (&at, from, to) |*v, a, b| v.* = a + (b - a) * u;
                out[t] = .{
                    .move = key.move,
                    .frame = key.frame,
                    .x = @round(at[0]),
                    .y = @round(at[1]),
                    .lift = @round(at[2] + 4 * key.hop * part * (1 - part)),
                    .deg = at[3],
                    .flip = key.flip,
                    .quarter = key.quarter,
                    .bare = key.bare,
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
pub fn put(c: Canvas, rig: FormRig, frame: usize, x: f64, gy: f64, how: Put) void {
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

pub fn turned(at: [2]f64, quarter: u8) [2]f64 {
    return switch (quarter % 4) {
        0 => at,
        1 => .{ -at[1], at[0] },
        2 => .{ -at[0], -at[1] },
        else => .{ at[1], -at[0] },
    };
}

const view_move = "arm_fg_view";
/// which eighth of a turn a pose is seen from: 0 to the right, then against the clock
pub fn view_of(move: []const u8) ?usize {
    return if (std.mem.startsWith(u8, move, view_move)) move[view_move.len] - '0' else null;
}

pub fn body(c: Canvas, cast: Cast, pose: Pose, solid: ?Color) void {
    form_fx.shade(c, pose.x, pose.y + 1, @max(4, 7 - pose.lift / 8));
    figure(c, cast, pose, solid, 1);
}

pub fn ghost(c: Canvas, cast: Cast, pose: Pose, color: Color, keep: f64) void {
    figure(c, cast, pose, color, keep);
}

fn figure(c: Canvas, cast: Cast, pose: Pose, solid: ?Color, keep: f64) void {
    put(c, cast.rig(pose.move), pose.frame, pose.x, pose.y - pose.lift, .{
        .flip = pose.flip,
        .quarter = pose.quarter,
        .solid = solid,
        .keep = keep,
    });
    const view = view_of(pose.move) orelse return;
    turned_head.put(c, view, hand(cast, pose, "neck"), solid, keep);
}

pub fn hand(cast: Cast, pose: Pose, name: []const u8) [2]f64 {
    const hub = 10;
    const m = cast.rig(pose.move).mark(name, pose.frame, 0, hub);
    const at = turned(.{ if (pose.flip) -m.x else m.x, m.y }, pose.quarter);
    return .{ @round(pose.x + at[0]), @round(pose.y - pose.lift - hub + at[1]) };
}

/// the frame of a blow that does not come
pub const never = frames;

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

// drawn by the game: src/game/art/form/cyborg/fangs/
const blades = @import("cyborg_drawn").fang_blade;
pub const Blade = blades.Blade;
pub const blade = blades.blade;
pub const tip = blades.tip;
pub const Side = blades.Side;
pub const Sweep = blades.Sweep;
pub const sweep = blades.sweep;
pub const Shape = blades.Shape;
pub const Bits = blades.Bits;
pub const bits = blades.bits;
pub const dust = blades.dust;
pub const rays = blades.rays;
pub const furrow = blades.furrow;
