//! a foe by its facings, him without his machine arm, light on the grass

const std = @import("std");
const palette = @import("palette");
const cyborg_drawn = @import("cyborg_drawn");
const Canvas = @import("../../Canvas.zig");
const form_fx = @import("../../fx.zig");
const cyborg_ideas = @import("../../cyborg_ideas.zig");
const art = @import("art");
const FormRig = @import("../../Rig.zig");
const foe_views = @import("../auger/foe_views.zig");
const ease = @import("engine:ease.zig");

pub const float = form_fx.float;
pub const noise = form_fx.noise;
pub const ground = form_fx.ground;
pub const Color = palette.Color;
pub const Cast = cyborg_ideas.Cast;
pub const Pose = cyborg_ideas.Pose;
pub const since = cyborg_ideas.since;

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

pub const polar = cyborg_drawn.debris.polar;
pub const blade = cyborg_drawn.debris.blade;
pub const scatter = cyborg_drawn.debris.scatter;
pub const puff = cyborg_drawn.debris.puff;
pub const rays = cyborg_drawn.debris.rays;
pub const machine = cyborg_drawn.jointed.arm;
pub const fist = cyborg_drawn.jointed.fist;
pub const palm = cyborg_drawn.jointed.palm;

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
    const put: FormRig.Put = .{ .flip = quarter == 0, .recolor = how.solid };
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
