//! effect helpers shared by the form strips: noise, dim, ranks and the effect shapes

const std = @import("std");
const Canvas = @import("Canvas.zig");
const FormRig = @import("Rig.zig");
const art = @import("art");
const palette = @import("palette");
const cyborg_drawn = @import("cyborg_drawn");

pub const ground: f64 = Canvas.ground_y;

pub const float = cyborg_drawn.ink.float;
pub const noise = cyborg_drawn.ink.noise;
// the grass at night: the ground darkens, the rest stays
pub fn dim(c: Canvas) void {
    const green = @backingInt(palette.Color.green);
    const lime = @backingInt(palette.Color.lime);
    for (c.px) |*index| index.* = switch (index.*) {
        green => @backingInt(palette.Color.navy),
        lime => @backingInt(palette.Color.blue),
        else => index.*,
    };
}

const load_light = cyborg_drawn.load_light;
pub const rank = load_light.rank;
pub const Tint = load_light.Tint;

pub fn body(c: Canvas, rig: FormRig, frame: usize, cx: f64, gy: f64, tint: ?Tint) void {
    const rows = rig.frames[frame];
    const ox = @round(cx - rig.spec.center);
    const oy = @round(gy - rig.spec.ground);
    for (rows, 0..) |row, j| for (row, 0..) |g, i| {
        if (!solid_px(g)) continue;
        const x = ox + float(i);
        const y = oy + float(j);
        const color: palette.Color = @fromBackingInt(@as(u4, @intCast(g)));
        if (tint) |t| {
            if (color != .ink and std.math.hypot(x - t.x, y - t.y) <= t.radius) {
                c.put(x, y, if (t.solid) |s| s else t.ramp[@min(3, rank(color) -| 1 + t.shift)]);
                continue;
            }
        }
        c.put_raw(x, y, g);
    };
}

// a row px that is neither clear nor the hole
fn solid_px(index: u8) bool {
    return index != @backingInt(palette.Color.clear) and index != art.Grid.hole;
}

pub fn ghost(
    c: Canvas,
    rig: FormRig,
    frame: usize,
    cx: f64,
    gy: f64,
    color: palette.Color,
    keep: f64,
) void {
    const rows = rig.frames[frame];
    const ox = @round(cx - rig.spec.center);
    const oy = @round(gy - rig.spec.ground);
    for (rows, 0..) |row, j| for (row, 0..) |src, i| {
        if (!solid_px(src)) continue;
        const x = ox + float(i);
        const y = oy + float(j);
        if (keep < 1 and !Canvas.keep_at(x, y, keep)) continue;
        c.put(x, y, color);
    };
}

pub const oval = cyborg_drawn.ink.oval;
pub const loop = cyborg_drawn.ink.loop;
pub const orb = cyborg_drawn.ink.orb;
pub const ragged = cyborg_drawn.ink.ragged;
pub const ray = cyborg_drawn.ink.ray;
pub const star = cyborg_drawn.ink.star;
pub const hoop = cyborg_drawn.ink.hoop;
pub const twinkle = cyborg_drawn.ink.twinkle;
pub fn stamp(c: Canvas, rows: []const []const u8, x: f64, y: f64, keep: f64) void {
    const h = float(rows.len);
    const w = float(rows[0].len);
    for (rows, 0..) |row, j| for (row, 0..) |g, i| {
        if (g == @backingInt(palette.Color.clear)) continue;
        const px = @round(x - w / 2) + float(i);
        const py = @round(y - h / 2) + float(j);
        if (keep < 1 and !Canvas.keep_at(px, py, keep)) continue;
        c.put_index(px, py, g);
    };
}

pub const converge = cyborg_drawn.ink.converge;
pub fn shade(c: Canvas, cx: f64, gy: f64, half: f64) void {
    var x = -half;
    while (x <= half) : (x += 1) {
        if (Canvas.keep_at(cx + x, gy, 0.6)) c.put(cx + x, gy, .navy);
        if (@abs(
            x,
        ) < half - 2 and Canvas.keep_at(cx + x, gy + 1, 0.3)) c.put(cx + x, gy + 1, .navy);
    }
}

pub const stamp_solid = cyborg_drawn.ink.stamp_solid;
pub fn aura(
    c: Canvas,
    rig: FormRig,
    frame: usize,
    cx: f64,
    gy: f64,
    t: usize,
    colors: []const palette.Color,
    rings: usize,
    flame: f64,
    keep: f64,
) void {
    var masks: [128]u128 = @splat(0);
    const rows = rig.frames[frame];
    for (rows, masks[0..rows.len]) |row, *mask| for (row, 0..) |g, i| {
        if (solid_px(g)) mask.* |= @as(u128, 1) << @intCast(i);
    };
    load_light.aura(c, .{
        .rows = masks[0..rows.len],
        .columns = rows[0].len,
        .feet = .{ rig.spec.center, rig.spec.ground },
    }, .{ cx, gy }, t, .{
        .colors = colors[0..3].*,
        .rings = rings,
        .flame = flame,
        .keep = keep,
    });
}
