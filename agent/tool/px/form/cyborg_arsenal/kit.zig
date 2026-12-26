//! what the tools' strips share: a layer with a drawn edge, the bodies off the ground, debris

const std = @import("std");
const palette = @import("palette");
const cyborg_drawn = @import("cyborg_drawn");
const art = @import("art");
const ease = @import("engine:ease.zig");
const Canvas = @import("../Canvas.zig");
const form_fx = @import("../fx.zig");
const FormRig = @import("../Rig.zig");
const cyborg_ideas = @import("../cyborg_ideas.zig");

pub const Color = palette.Color;
pub const Cast = cyborg_ideas.Cast;
pub const Pose = cyborg_ideas.Pose;
pub const Key = cyborg_ideas.Key;
pub const float = form_fx.float;
pub const noise = form_fx.noise;
pub const ground = form_fx.ground;
pub const since = cyborg_ideas.since;
pub const tau = std.math.tau;

pub const hot = cyborg_drawn.ink.hot;
pub const soil = cyborg_drawn.ink.soil;
pub const dust = cyborg_drawn.ink.dust;

/// drawn apart, then laid on the frame with an edge round its shape
pub fn fresh(cast: Cast) !Canvas {
    const layer = try cast.env.canvas(9);
    @memset(layer.px, 0);
    return layer;
}

pub fn lay(c: Canvas, layer: Canvas, edge: Color, floor: f64) void {
    for (0..c.h) |y| {
        if (float(y) > floor) break;
        for (0..c.w) |x| {
            const i = y * c.w + x;
            if (layer.px[i] != 0) {
                c.px[i] = layer.px[i];
                continue;
            }
            const near = (x > 0 and layer.px[i - 1] != 0) or
                (x + 1 < c.w and layer.px[i + 1] != 0) or
                (y > 0 and layer.px[i - c.w] != 0) or
                (y + 1 < c.h and layer.px[i + c.w] != 0);
            if (near) c.set(x, y, edge);
        }
    }
    @memset(layer.px, 0);
}

/// the layer torn open: cells of about 3 px go, more with `torn` 0 to 1
pub fn tear(layer: Canvas, torn: f64, seed: usize) void {
    for (0..layer.h) |y| for (0..layer.w) |x| {
        const cell = noise((x + y / 2) / 3 + seed * 7, (y + x / 3) / 2 + seed);
        if (cell < torn) layer.px[y * layer.w + x] = 0;
    };
}

pub const Stand = struct {
    lift: f64 = 0,
    flip: bool = false,
    // head down
    over: bool = false,
    floor: f64 = 63,
    solid: ?Color = null,
};

/// his body anywhere: in the air, turned round, half in the earth
pub fn figure(c: Canvas, cast: Cast, pose: Pose, how: Stand) void {
    const half = @max(3, 7 - how.lift * 0.12);
    form_fx.shade(c, pose.x, ground + 1, half);
    const rig = cast.rig(pose.move);
    const rows = rig.frames[pose.frame];
    const left = @round(pose.x - rig.spec.center);
    const top = @round(ground - how.lift - rig.spec.ground);
    for (rows, 0..) |row, j| for (row, 0..) |index, i| {
        if (index == 0 or index == art.Grid.hole) continue;
        const down = if (how.over) @as(f64, 46 + 27) - float(j) else float(j);
        const across = if (how.flip) 48 - float(i) else float(i);
        const y = top + down;
        if (y > how.floor) continue;
        const ink = index == @backingInt(Color.ink);
        if (how.solid != null and !ink) {
            c.put(left + across, y, how.solid.?);
        } else c.put_raw(left + across, y, index);
    };
}

pub fn hand_of(cast: Cast, pose: Pose, how: Stand) [2]f64 {
    const m = cast.mark("fist", pose);
    const x = if (how.flip) 2 * pose.x - m[0] else m[0];
    const y = if (how.over) ground - (m[1] - (ground - 19)) else m[1];
    return .{ x, y - how.lift };
}

pub const Mob = struct {
    lift: f64 = 0,
    hurt: ?usize = null,
    flash: bool = false,
    flip: bool = true,
    walk: ?usize = null,
    floor_shade: bool = true,
};

pub fn crab(c: Canvas, cast: Cast, t: usize, x: f64, mob: Mob) !void {
    if (mob.floor_shade) form_fx.shade(c, x, ground + 1, @max(3, 7 - mob.lift * 0.12));
    const rig = pick: {
        if (mob.hurt != null) break :pick cast.crab_hurt;
        if (mob.walk != null) break :pick cast.crab_walk;
        break :pick cast.crab_idle;
    };
    const frame = mob.hurt orelse if (mob.walk) |w| w % rig.frames.len else (t / 6) % 2;
    try rig.put(cast.env.arena, c, @min(frame, rig.frames.len - 1), x, ground - mob.lift, .{
        .flip = mob.flip,
        .recolor = if (mob.flash) .snow else null,
    });
}

pub const toss = cyborg_drawn.ink.toss;
pub const mix = cyborg_drawn.ink.mix;
pub const bend = cyborg_drawn.ink.bend;
pub const polar = cyborg_drawn.ink.polar;
pub const bar = cyborg_drawn.ink.bar;
pub const oval = cyborg_drawn.ink.oval;
pub const rope = cyborg_drawn.ink.rope;
pub const Clods = cyborg_drawn.ink.Clods;
pub const clods = cyborg_drawn.ink.clods;
pub const Sparks = cyborg_drawn.ink.Sparks;
pub const sparks = cyborg_drawn.ink.sparks;
/// a ball of dust off the strips' ground
pub fn puff(c: Canvas, x: f64, y: f64, r0: f64, age: usize, life: f64, seed: usize) void {
    cyborg_drawn.ink.puff(c, x, y, r0, age, life, seed, ground + 1);
}
pub const burst = cyborg_drawn.ink.burst;
/// the grass round a light, one step up
pub fn glow(c: Canvas, x: f64, r: f64, near: Color) void {
    if (r < 1) return;
    for (0..c.h) |row| for (0..c.w) |col| {
        const d = std.math.hypot(float(col) - x, (float(row) - ground) * 2.6) / r;
        if (d > 1) continue;
        const index = c.px[row * c.w + col];
        if (index != @backingInt(Color.green) and index != @backingInt(Color.lime)) continue;
        if (d < 0.4 and Canvas.keep_at(float(col), float(row), 0.5 - d * 0.6)) {
            c.set(col, row, near);
        } else if (Canvas.keep_at(float(col), float(row), 1.3 * (1 - d))) c.set(col, row, .lime);
    };
}

pub const click = cyborg_drawn.ink.click;
const banger_spec: FormRig.Spec = .{
    .frame_w = 64,
    .center = 32,
    .ground = 30,
    .mark_dx = 0,
    .mark_dy = 0,
};

pub const Heavy = struct { flash: bool = false, hurt: ?usize = null, walks: bool = false };

/// a heavy mob, the banger: light blows shove it a little, nothing lifts or holds it
pub fn banger(c: Canvas, cast: Cast, t: usize, x: f64, how: Heavy) !void {
    const name = if (how.hurt != null) "banger_hurt" else "banger_walk";
    const rig = try cast.env.rig(name, banger_spec);
    form_fx.shade(c, x, ground + 1, 9);
    const frame = how.hurt orelse if (how.walks) t / 6 else 0;
    try rig.put(cast.env.arena, c, frame % rig.frames.len, x, ground, .{
        .flip = true,
        .recolor = if (how.flash) .snow else null,
    });
}
