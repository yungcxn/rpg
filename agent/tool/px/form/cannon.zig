//! the cannon form's strip frames: charge, shot, hit and the open part

const std = @import("std");
const palette = @import("palette");
const Env = @import("Env.zig");
const Canvas = @import("Canvas.zig");
const FormStrip = @import("Strip.zig");
const Rig = @import("Rig.zig");
const form_fx = @import("fx.zig");
const top_shot = @import("cannon/top_shot.zig");
const charge = @import("cannon/charge.zig");
const cannon_shot = @import("cannon/shot.zig");
const open = @import("cannon/open.zig");

pub const frames = 156;
pub const width = 220;
pub const reach = [5]usize{ 0, 14, 34, 60, 92 };
pub const start = 4;
pub const ramps = [5][]const palette.Color{
    &.{ .rust, .sand, .peach, .snow },
    &.{ .navy, .blue, .sky, .snow },
    &.{ .red, .orange, .sand, .snow },
    &.{ .purple, .blue, .sky, .snow },
    &.{ .purple, .red, .pink, .snow },
};

// a level's look on the cyborg: its color swaps, from to
const swaps = [5][]const [2]palette.Color{
    &.{.{ .sky, .sand }},
    &.{},
    &.{},
    &.{ .{ .peach, .sky }, .{ .pink, .blue } },
    &.{
        .{ .sky, .red },    .{ .navy, .wine },  .{ .blue, .purple },
        .{ .peach, .pink }, .{ .sand, .peach }, .{ .lime, .purple },
    },
};

pub const maps = blk: {
    var out: [5][16]palette.Color = undefined;
    for (&out, swaps) |*map, level_swaps| {
        for (map, 0..) |*color, i| color.* = @fromBackingInt(i);
        for (level_swaps) |swap| map[@backingInt(swap[0])] = swap[1];
    }
    break :blk out;
};

pub fn aura_of(
    canvas: Canvas,
    rig: Rig,
    frame: usize,
    cx: f64,
    gy: f64,
    t: usize,
    stage: usize,
) void {
    switch (stage) {
        2 => form_fx.aura(canvas, rig, frame, cx, gy, t, &.{ .orange, .orange, .sand }, 1, 3, 0.55),
        3 => form_fx.aura(canvas, rig, frame, cx, gy, t, &.{ .blue, .purple, .sky }, 2, 5, 0.8),
        4 => form_fx.aura(
            canvas,
            rig,
            frame,
            cx,
            gy,
            t,
            if (t % 2 == 0) &.{ .red, .purple, .pink } else &.{ .purple, .red, .snow },
            2,
            8,
            0.95,
        ),
        else => {},
    }
}
pub const prism = [_]palette.Color{ .sky, .snow, .peach, .sand, .sky, .lime };

pub const range = [5]f64{ 34, 52, 74, 100, 132 };
const flight = [5]usize{ 5, 8, 11, 15, 20 };
const heavy = [5]f64{ 1.2, 1.6, 1.9, 2.3, 2.7 };
pub const open_len = [5]usize{ 2, 2, 3, 3, 4 };

pub fn release_of(level: usize) usize {
    const hold = [5]usize{ 2, 6, 6, 6, 14 };
    return start + reach[level - 1] + hold[level - 1];
}

pub fn stage_at(c: usize) usize {
    var s: usize = 0;
    for (reach[1..], 1..) |r, i| {
        if (c >= r) s = i;
    }
    return s;
}

pub fn travel(level_index: usize, j: f64) f64 {
    const t = @min(1.0, j / form_fx.float(flight[level_index]));
    return range[level_index] * (0.08 * t + 0.92 * std.math.pow(f64, t, heavy[level_index]));
}

pub fn standing(env: Env, level: usize) ![]Canvas {
    const gun = try env.rig("cannon", Env.cyborg_spec);
    const brace = try env.rig("brace", Env.cyborg_spec);
    const out = try env.arena.alloc(Canvas, frames);
    const level_index = level - 1;
    const rel = release_of(level);
    const cx: f64 = 22;
    const aim = gun.mark("fist", 2, cx, form_fx.ground);
    const mx = aim.x + 3;
    const my = aim.y - 0.5;
    const after = [_]usize{ 3, 3, 4, 4, 5, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 7, 7 };
    const ol = open_len[level_index];
    const fl = flight[level_index];
    const kick = [5]f64{ 0, 0, 2, 3, 7 };
    for (out, 0..) |*canvas, t| {
        canvas.* = try env.canvas(7);
        var body_frame: usize = 0;
        var rig = gun;
        var bx = cx;
        var tint: ?form_fx.Tint = null;
        var cpt: [2]f64 = .{ 0, 0 };
        const charging = t >= start and t < rel;
        const c = if (t >= start) t - start else 0;
        const stage = if (charging) stage_at(c) else 0;
        if (charging) {
            rig = brace;
            body_frame = ((t - start) / 6) % 2;
            const m = brace.mark("fist", body_frame, cx, form_fx.ground);
            cpt = .{ m.x + 2.5, m.y - 1 };
            tint = charge.flash_of(stage, t, c, cpt[0], cpt[1]);
            charge.pool(canvas.*, c, stage, cx);
        } else if (t >= rel) {
            const a = t - rel;
            body_frame = if (a < after.len) after[a] else 0;
            const back = switch (a) {
                0...2 => form_fx.float(a + 1) / 3,
                3...13 => 1,
                else => @max(0.0, 1 - form_fx.float(a - 13) / 8),
            };
            bx = cx - @round(kick[level_index] * back);
            if (level >= 4 and a < 2) tint = .{
                .ramp = ramps[level_index],
                .shift = 1,
                .x = mx,
                .y = my,
                .radius = 6,
            };
            if (kick[level_index] >= 2 and a >= 1 and a < 6) form_fx.ragged(
                canvas.*,
                bx + 6,
                form_fx.ground - 1,
                1 + form_fx.float(a) * 0.4,
                0.6,
                .rust,
                a,
                0.8,
            );
        }
        const dims = (level == 5 and t >= rel and t < rel + 3) or (level == 4 and t == rel);
        if (dims) form_fx.dim(canvas.*);
        form_fx.shade(canvas.*, bx, form_fx.ground + 1, 7);
        const k = if (t >= rel) t - rel else 0;
        const flying = t >= rel and k >= ol and k - ol <= fl;
        const j = if (flying) form_fx.float(k - ol) else 0;
        const lead = [5]f64{ 2, 5, 6, 8, 15 };
        const sx = mx + lead[level_index] + travel(level_index, j);
        const v = if (flying and j > 0) travel(level_index, j) - travel(level_index, j - 1) else 0;
        if (flying and level >= 3) {
            form_fx.oval(canvas.*, sx, form_fx.ground, 2 + form_fx.float(level), 1.2, .navy, 0.55);
        }
        canvas.remap = if (charging) &maps[stage] else &maps[level_index];
        if (charging) aura_of(canvas.*, rig, body_frame, bx, form_fx.ground, t, stage);
        form_fx.body(canvas.*, rig, body_frame, bx, form_fx.ground, tint);
        if (charging) charge.frame(canvas.*, t, c, stage, cpt[0], cpt[1], cx, form_fx.ground);
        if (t >= rel) {
            if (k < ol) {
                if (level == 5) top_shot.swell(
                    canvas.*,
                    k,
                    mx + lead[level_index],
                    my,
                ) else open.frame(canvas.*, level, k, mx, my, t);
            } else if (k - ol < fl) {
                if (level == 5) {
                    top_shot.fly(canvas.*, k, sx, my, v);
                } else cannon_shot.fly(canvas.*, level, k, sx, my, v);
            } else {
                const end_x = mx + lead[level_index] + range[level_index];
                cannon_shot.end(canvas.*, level, k - ol - fl, end_x, my);
            }
        }
        canvas.remap = null;
    }
    return out;
}

fn strip(comptime level: usize) FormStrip {
    const make = struct {
        fn make(env: Env) anyerror![]Canvas {
            return standing(env, level);
        }
    }.make;
    const name = std.fmt.comptimePrint("cannon_{d}", .{level});
    return .{ .name = name, .frames = frames, .make = make, .w = width };
}

pub const strips = [_]FormStrip{ strip(1), strip(2), strip(3), strip(4), strip(5) };
